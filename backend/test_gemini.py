import google.generativeai as genai
import os
from dotenv import load_dotenv

load_dotenv()

api_key = os.getenv("GEMINI_API_KEY")
if api_key:
    try:
        genai.configure(api_key=api_key)
        model_name = 'models/gemini-3-flash-preview'
        print(f"Testing with {model_name}...")
        model = genai.GenerativeModel(model_name)
        response = model.generate_content("Say hello in 10 words.")
        print(f"Response: {response.text}")
    except Exception as e:
        print(f"Error: {e}")
else:
    print("No GEMINI_API_KEY found.")
