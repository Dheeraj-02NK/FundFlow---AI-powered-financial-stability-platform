import os
import requests
import json
import google.generativeai as genai
from django.conf import settings
from django.contrib.auth.models import User
from api.models import Income, Expense, EmergencyFund, StabilityMetrics, AIChatMessage

def get_gemini_api_key():
    return getattr(settings, 'GEMINI_API_KEY', os.environ.get('GEMINI_API_KEY', ''))

def get_openrouter_api_key():
    return getattr(settings, 'OPENROUTER_API_KEY', os.environ.get('OPENROUTER_API_KEY', ''))

def get_openrouter_model():
    return getattr(settings, 'OPENROUTER_MODEL', os.environ.get('OPENROUTER_MODEL', 'google/gemma-4-31b-it:free'))

def generate_coach_response(user: User, user_message: str) -> str:
    # 1. Fetch user financial profile for system context
    try:
        metrics = StabilityMetrics.objects.filter(user=user).latest('calculated_at')
    except StabilityMetrics.DoesNotExist:
        from api.services.stability_engine import calculate_metrics
        metrics = calculate_metrics(user)

    ef, _ = EmergencyFund.objects.get_or_create(user=user)
    
    recent_incomes = Income.objects.filter(user=user)[:5]
    recent_expenses = Expense.objects.filter(user=user)[:5]

    incomes_summary = ", ".join([f"${inc.amount} ({inc.category} on {inc.date})" for inc in recent_incomes])
    expenses_summary = ", ".join([f"${exp.amount} ({exp.category} on {exp.date})" for exp in recent_expenses])

    # 2. Build detailed system instructions
    system_instruction = (
        "You are 'FlowFund AI Coach', a premium, trustworthy, minimal, and data-focused AI financial coach "
        "designed specifically for freelancers, gig workers, and self-employed individuals with irregular incomes.\n"
        "Your tone is professional, encouraging, analytical, and highly structured (like Stripe/Linear/Revolut design languages, clear and precise).\n"
        "Avoid fluff or overly energetic generic financial advisor tropes. Speak in concrete numbers and actionable suggestions.\n\n"
        f"Here is the financial profile of the user you are talking to:\n"
        f"- Username: {user.username}\n"
        f"- Stability Score: {metrics.stability_score:.1f}/100\n"
        f"- Income Volatility Score: {metrics.volatility_score:.1f}/100 (higher means highly irregular income)\n"
        f"- Monthly Average Income: ${metrics.monthly_average:.2f}\n"
        f"- Cash Runway: {metrics.runway_months:.1f} months\n"
        f"- Best Month Income: ${metrics.best_month_amount:.2f}\n"
        f"- Worst Month Income: ${metrics.worst_month_amount:.2f}\n"
        f"- Emergency Fund: ${ef.current_amount:.2f} saved out of a target of ${ef.target_amount:.2f} (Monthly contribution: ${ef.monthly_contribution:.2f})\n"
        f"- Recent Incomes: {incomes_summary if incomes_summary else 'No income records yet'}\n"
        f"- Recent Expenses: {expenses_summary if expenses_summary else 'No expense records yet'}\n\n"
        "When answering:\n"
        "1. Ground your advice in their irregular income profile (e.g. if volatility is high, advise building a larger runway before investing or spending).\n"
        "2. If they ask about affordability, calculate if it fits into their runway and average surplus, adjusting for worst-case months.\n"
        "3. Structure your responses with clear markdown bullets. Use bolding for key terms. Keep answers concise, and directly address the user's prompt.\n"
    )

    # 3. Retrieve recent chat history for context (last 10 messages)
    chat_history = AIChatMessage.objects.filter(user=user).order_by('created_at')[:10]

    # Save user message to database
    AIChatMessage.objects.create(user=user, role='user', content=user_message)

    openrouter_key = get_openrouter_api_key()
    gemini_key = get_gemini_api_key()

    # Priority 1: OpenRouter
    if openrouter_key:
        try:
            # Map history to OpenAI format
            messages = [{"role": "system", "content": system_instruction}]
            for msg in chat_history:
                messages.append({
                    "role": "assistant" if msg.role == 'model' else "user",
                    "content": msg.content
                })
            messages.append({"role": "user", "content": user_message})

            headers = {
                "Authorization": f"Bearer {openrouter_key}",
                "Content-Type": "application/json",
                "HTTP-Referer": "http://127.0.0.1:8000",
                "X-Title": "FlowFund AI Coach"
            }

            payload = {
                "model": get_openrouter_model(),
                "messages": messages
            }

            response = requests.post(
                "https://openrouter.ai/api/v1/chat/completions",
                headers=headers,
                data=json.dumps(payload),
                timeout=25
            )

            if response.status_code == 200:
                response_data = response.json()
                response_text = response_data['choices'][0]['message']['content']
                AIChatMessage.objects.create(user=user, role='model', content=response_text)
                return response_text
            else:
                error_msg = f"OpenRouter Error {response.status_code}: {response.text}"
                AIChatMessage.objects.create(user=user, role='model', content=error_msg)
                return error_msg
        except Exception as e:
            error_msg = f"Sorry, I encountered an error communicating with OpenRouter: {str(e)}"
            AIChatMessage.objects.create(user=user, role='model', content=error_msg)
            return error_msg

    # Priority 2: Gemini SDK
    elif gemini_key:
        try:
            contents = []
            for msg in chat_history:
                contents.append({
                    "role": "user" if msg.role == "user" else "model",
                    "parts": [msg.content]
                })
            contents.append({
                "role": "user",
                "parts": [user_message]
            })

            genai.configure(api_key=gemini_key)
            model = genai.GenerativeModel(
                model_name="gemini-1.5-flash",
                system_instruction=system_instruction
            )
            response = model.generate_content(contents)
            response_text = response.text

            AIChatMessage.objects.create(user=user, role='model', content=response_text)
            return response_text

        except Exception as e:
            error_msg = f"Sorry, I encountered an error while communicating with my Gemini brain: {str(e)}"
            AIChatMessage.objects.create(user=user, role='model', content=error_msg)
            return error_msg

    # Fallback if no keys are available
    else:
        fallback_msg = (
            "Hi, I'm your FlowFund AI Coach. It looks like neither Gemini nor OpenRouter API Keys are configured. "
            "However, looking at your financial profile: your stability score is **{:.1f}/100** with a runway of **{:.1f} months**. "
            "Please configure your API key in the environment to enable conversation!"
        ).format(metrics.stability_score, metrics.runway_months)
        
        AIChatMessage.objects.create(user=user, role='model', content=fallback_msg)
        return fallback_msg
