# Coalescence - A Heads Up Clone

Coalescence is a mobile party game inspired by the popular game "Heads Up!". It's built with Flutter and offers a fun and interactive experience for you and your friends.

## Features

-   **Multiple Categories:** Play with a variety of built-in categories.
-   **Custom Categories:** Create your own categories with your own list of words.
-   **Gemini Integration:** Use the power of Google's Gemini to automatically generate words for your custom categories.
-   **Dark Mode:** Enjoy the game in a sleek dark theme.
-   **Sound Effects:** Sound effects for correct answers and passes.
-   **Vibration:** Haptic feedback for game events (don't work).
-   **File Import:** Import words for your custom categories from a `.txt` file.

## How to Play

1.  **Select a Category:** Choose a category from the main screen.
2.  **Start the Game:** Place your phone on your forehead.
3.  **Guess the Word:** Your friends will give you clues to guess the word on the screen.
4.  **Tilt to Score:**
    -   Tilt the phone **down** for a correct answer.
    -   Tilt the phone **up** to pass.
5.  **Score:** Try to guess as many words as you can before the time runs out!

## Custom Categories

You can create your own categories with a custom list of words.

1.  **Add a Category:** From the main screen, tap the "Add Category" button.
2.  **Name Your Category:** Give your category a name.
3.  **Add Words:**
    -   Manually type in words.
    -   Import words from a `.txt` file.
    -   Use the Gemini integration to generate words automatically.

## Gemini Integration

To use the Gemini integration, you need to provide your own API key.

1.  **Get an API Key:** Get a Gemini API key from Google AI Studio.
2.  **Set the API Key:**
    -   Go to the **Settings** page from the main screen.
    -   Enter your API key and tap "Save".
3.  **Generate Words:** When creating a custom category, enter a category name and tap the "Generate Words with Gemini" button.

## Installation

1.  **Clone the repository:**
    ```bash
    git clone https://github.com/jposo/coalescence.git
    ```
2.  **Install dependencies:**
    ```bash
    flutter pub get
    ```
3.  **Run the app:**
    ```bash
    flutter run
    ```
