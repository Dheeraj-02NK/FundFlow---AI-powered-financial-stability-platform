import requests
import json
import os
import sys

BASE_URL = "http://127.0.0.1:8000/api"

class FlowFundClient:
    def __init__(self):
        self.token = None
        self.headers = {}

    def login(self, email, password):
        print(f"Connecting to {BASE_URL}...")
        try:
            res = requests.post(f"{BASE_URL}/auth/login/", json={
                "username": email,
                "password": password
            })
            if res.status_code == 200:
                self.token = res.json()["access"]
                self.headers = {"Authorization": f"Bearer {self.token}"}
                print("✓ Successfully logged in!")
                return True
            else:
                print(f"✗ Login failed: {res.text}")
                return False
        except Exception as e:
            print(f"✗ Connection error: {e}")
            return False

    def get_dashboard(self):
        res = requests.get(f"{BASE_URL}/dashboard/", headers=self.headers)
        if res.status_code == 200:
            data = res.json()
            print("\n" + "="*50)
            print("         FLOWFUND FINANCIAL HEALTH REPORT         ")
            print("="*50)
            print(f"Stability Score       : {data['stability_score']:.1f}/100")
            print(f"Income Volatility     : {data['volatility_score']:.1f}%")
            print(f"Cash Runway           : {data['runway_months']:.2f} months")
            print(f"Income Monthly Avg    : ${data['monthly_average']:.2f}")
            print(f"Best Month Income     : ${data['best_month_amount']:.2f}")
            print(f"Worst Month Income    : ${data['worst_month_amount']:.2f}")
            print(f"Risk Assessment Level : {data['risk_level'].upper()}")
            
            ef = data['emergency_fund']
            print("\n--- Emergency Savings Planner ---")
            print(f"Target Goal           : ${ef['target_amount']:.2f}")
            print(f"Current Savings       : ${ef['current_amount']:.2f}")
            print(f"Progress              : {ef['progress_percentage']:.1f}%")
            print(f"Monthly Target        : ${ef['monthly_contribution']:.2f}/mo")
            print("="*50 + "\n")
        else:
            print(f"✗ Error: {res.text}")

    def add_income(self):
        print("\n--- Record New Income ---")
        try:
            amount = float(input("Amount ($): "))
            category = input("Category (gig_work / freelance / salary / investment / other): ").strip()
            source = input("Source (e.g. Fiverr, Upwork): ").strip()
            desc = input("Notes: ").strip()
            date = input("Date (YYYY-MM-DD) [press Enter for today]: ").strip()
            if not date:
                from datetime import date as dt
                date = str(dt.today())

            res = requests.post(f"{BASE_URL}/income/", headers=self.headers, json={
                "amount": amount,
                "category": category if category else "other",
                "date": date,
                "source": source,
                "description": desc
            })
            if res.status_code == 201:
                print("✓ Income entry recorded successfully!")
            else:
                print(f"✗ Failed: {res.text}")
        except Exception as e:
            print(f"✗ Input error: {e}")

    def add_expense(self):
        print("\n--- Record New Expense ---")
        try:
            amount = float(input("Amount ($): "))
            category = input("Category (housing / utilities / groceries / transportation / entertainment / business / other): ").strip()
            desc = input("Notes: ").strip()
            date = input("Date (YYYY-MM-DD) [press Enter for today]: ").strip()
            if not date:
                from datetime import date as dt
                date = str(dt.today())

            res = requests.post(f"{BASE_URL}/expense/", headers=self.headers, json={
                "amount": amount,
                "category": category if category else "other",
                "date": date,
                "description": desc
            })
            if res.status_code == 201:
                print("✓ Expense entry recorded successfully!")
            else:
                print(f"✗ Failed: {res.text}")
        except Exception as e:
            print(f"✗ Input error: {e}")

    def get_forecast(self):
        res = requests.get(f"{BASE_URL}/forecast/", headers=self.headers)
        if res.status_code == 200:
            data = res.json()
            print("\n" + "="*50)
            print("         90-DAY CASH FLOW FORECAST TRAJECTORY     ")
            print("="*50)
            print(f"Starting Cash Balance: ${data['starting_cash']:.2f}")
            print(f"Avg Monthly Surplus  : ${data['monthly_average_income'] - data['monthly_average_expense']:.2f}")
            print("\nProjections:")
            print(f"{'Timeline':<12} | {'Base (Expected)':<15} | {'Optimistic':<12} | {'Pessimistic':<12}")
            print("-" * 60)
            for pt in data['forecast']:
                day_str = "Today" if pt['day'] == 0 else f"{pt['day']} Days"
                print(f"{day_str:<12} | ${pt['base']:<14.2f} | ${pt['optimistic']:<11.2f} | ${pt['pessimistic']:<11.2f}")
            print("="*50 + "\n")
        else:
            print(f"✗ Error: {res.text}")

    def ai_coach(self):
        print("\n" + "="*50)
        print("          CHAT WITH FLOWFUND AI COACH             ")
        print("    Type 'exit' or 'back' to return to menu       ")
        print("="*50)
        
        # Load history
        history_res = requests.get(f"{BASE_URL}/ai/coach/", headers=self.headers)
        if history_res.status_code == 200:
            for msg in history_res.json():
                sender = "AI Coach" if msg['role'] == 'model' else "You"
                print(f"\n[{sender}]: {msg['content']}")
        
        while True:
            try:
                user_msg = input("\nYou: ").strip()
                if not user_msg:
                    continue
                if user_msg.lower() in ['exit', 'back', 'quit']:
                    break
                
                print("... AI Coach is analyzing your stability metrics ...")
                res = requests.post(f"{BASE_URL}/ai/coach/", headers=self.headers, json={
                    "message": user_msg
                })
                if res.status_code == 200:
                    print(f"\n[AI Coach]: {res.json()['ai_response']}")
                else:
                    print(f"\n✗ Error: {res.text}")
            except KeyboardInterrupt:
                break
        print("="*50 + "\n")

def main():
    client = FlowFundClient()
    print("Welcome to FlowFund Testing Interface")
    if not client.login("test@flowfund.com", "password123"):
        sys.exit(1)

    while True:
        print("Select an option to test:")
        print("1. View Dashboard & Stability Scores")
        print("2. Add Income Transaction")
        print("3. Add Expense Transaction")
        print("4. Check 30/60/90-Day Projections")
        print("5. Talk to AI Financial Coach")
        print("6. Exit")
        choice = input("Option [1-6]: ").strip()
        
        if choice == '1':
            client.get_dashboard()
        elif choice == '2':
            client.add_income()
        elif choice == '3':
            client.add_expense()
        elif choice == '4':
            client.get_forecast()
        elif choice == '5':
            client.ai_coach()
        elif choice == '6':
            print("Goodbye!")
            break
        else:
            print("Invalid selection.")

if __name__ == "__main__":
    main()
