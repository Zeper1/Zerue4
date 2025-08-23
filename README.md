# Zerue App

A Flutter project for tracking work hours on film sets.

## Getting Started

1. **Enable Email/Password Authentication:** In your Firebase console, go to Authentication > Sign-in method and enable the Email/Password provider.

2. **Publish Security Rules:** Publish the `firestore.rules` and `storage.rules` files to your Firebase project.

3. **Run the App and Sign In:** Run the app and sign in with a new email and password. A new user with the "worker" role will be created.

4. **Test the Workflow:**
    - Go to the "Today" tab and tap "Entrar" to start a new workday.
    - Tap "Pausa" and "Reanudar" to record a meal break.
    - Tap "Salir" to end the workday.
    - Go to the "Resumen" tab to see the calculated totals for the day.
    - Go to the "Cal" tab to see the day's entry.
