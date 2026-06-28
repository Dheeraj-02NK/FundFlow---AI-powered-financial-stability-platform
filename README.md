# FlowFund Application

FlowFund is an AI-powered financial stability platform for freelancers, gig workers, and self-employed professionals.

## Running the Application

To run the application locally, you will need two separate terminal windows—one for the backend and one for the frontend.

### 1. Start the Django Backend

Open your first terminal window and run the following commands to activate the virtual environment and start the API server:

```bash
cd /media/dheeraj/E1/FundFlow
source venv/bin/activate
python backend/manage.py runserver 0.0.0.0:8000
```

*(Keep this terminal running in the background. If you get a "port is already in use" error, it means the backend is already running in another background process.)*

### 2. Start the Flutter Frontend (Web)

Open a second terminal window. Since Flutter is installed locally on this machine, you MUST run the `export PATH` command first so your terminal knows where the `flutter` command is located:

```bash
export PATH="$PATH:/media/dheeraj/E1/flutter/bin"
cd /media/dheeraj/E1/FundFlow/frontend
flutter run -d chrome --web-port=3000
```

Once the compilation finishes, it will automatically launch a Google Chrome window with your app running at `http://localhost:3000`.

**Development Tips:**
- While the Flutter app is running in the terminal, you can press **`r`** to instantly hot-reload any UI changes you make, or **`R`** to fully restart the app!
- If you close the terminal, the app will stop running. You can press `q` in the terminal to gracefully quit the Flutter application.
