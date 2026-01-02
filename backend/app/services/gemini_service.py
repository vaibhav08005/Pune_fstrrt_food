"""
Gemini AI Service

Handles all interactions with Google's Gemini API for:
- Natural language order parsing
- Language detection
- Menu inquiries
- Order clarifications
"""

import json
import logging
from datetime import datetime
from typing import Optional
import google.generativeai as genai

from ..config import settings, get_current_meal_type, get_ist_now
from ..prompts.order_prompt import get_order_system_prompt, get_follow_up_prompt

logger = logging.getLogger(__name__)


class GeminiService:
    """
    Service for interacting with Gemini AI.
    
    Handles the AI conversation flow for order processing.
    """
    
    def __init__(self):
        """Initialize the Gemini client with API key."""
        if not settings.gemini_api_key:
            logger.warning("Gemini API key not configured. AI features will be disabled.")
            self.model = None
            return
        
        genai.configure(api_key=settings.gemini_api_key)
        
        # Use Gemini Flash for fast and accurate processing
        self.model = genai.GenerativeModel(
            model_name="models/gemini-2.5-flash-preview-09-2025",
            generation_config={
                "temperature": 0.3,  # Lower temperature for more consistent outputs
                "top_p": 0.95,
                "top_k": 40,
                "max_output_tokens": 2048,
            }
        )
        
        # Conversation history for multi-turn support
        self.conversations: dict[str, list] = {}
    
    async def process_message(
        self, 
        message: str, 
        menu_items: list,
        session_id: str = "default"
    ) -> dict:
        """
        Process a customer message and return structured order data.
        
        Args:
            message: The customer's message (text or transcribed voice)
            menu_items: List of current menu items with availability
            session_id: Unique session ID for conversation continuity
            
        Returns:
            Parsed JSON response from Gemini
        """
        if not self.model:
            return self._fallback_response("AI service not available. Please use the menu to order.")
        
        try:
            # Get current time context
            now = get_ist_now()
            current_time = now.strftime("%I:%M %p")
            current_meal_types = get_current_meal_type(now.hour)
            
            # Generate system prompt
            system_prompt = get_order_system_prompt(
                menu_items=menu_items,
                current_time=current_time,
                current_meal_types=current_meal_types
            )
            
            # Build conversation
            if session_id not in self.conversations:
                self.conversations[session_id] = []
            
            # Add user message to history
            self.conversations[session_id].append({
                "role": "user",
                "content": message
            })
            
            # Build history for Gemini (format: list of {"role": "user|model", "parts": [text]})
            # Note: Gemini uses 'model' instead of 'assistant'
            gemini_history = []
            for msg in self.conversations[session_id]:
                # We skip the last message because we'll send it via chat.send_message
                if msg == self.conversations[session_id][-1]:
                    continue
                role = "model" if msg["role"] == "assistant" else "user"
                gemini_history.append({"role": role, "parts": [msg["content"]]})
            
            # Create chat with history
            chat = self.model.start_chat(history=gemini_history)
            
            # Send system prompt + message
            # Prepend system prompt only to the current message to ensure rules are followed
            full_prompt = f"{system_prompt}\n\nCustomer message: {message}"
            
            # Get response
            response = chat.send_message(full_prompt)
            response_text = response.text.strip()
            logger.info(f"Raw Gemini response: {response_text}")
            
            # Parse JSON from response
            parsed_response = self._parse_json_response(response_text)
            
            # Add assistant response to history
            self.conversations[session_id].append({
                "role": "assistant",
                "content": response_text
            })
            
            return parsed_response
            
        except Exception as e:
            logger.error(f"Error processing message with Gemini: {e}")
            return self._fallback_response(f"Sorry, I couldn't process that. Please try again.")
    
    def _parse_json_response(self, response_text: str) -> dict:
        """
        Extract and parse JSON from Gemini's response.
        
        Handles cases where JSON might be wrapped in markdown code blocks.
        """
        try:
            # Try to parse directly first
            return json.loads(response_text)
        except json.JSONDecodeError:
            pass
        
        # Try to extract JSON from code blocks
        import re
        json_match = re.search(r'```(?:json)?\s*([\s\S]*?)```', response_text)
        if json_match:
            try:
                return json.loads(json_match.group(1).strip())
            except json.JSONDecodeError:
                pass
        
        # Try to find JSON object in text
        json_match = re.search(r'\{[\s\S]*\}', response_text)
        if json_match:
            try:
                return json.loads(json_match.group(0))
            except json.JSONDecodeError:
                pass
        
        # Return fallback if parsing fails
        logger.warning(f"Failed to parse JSON from response: {response_text[:200]}")
        return self._fallback_response("I understood your request but had trouble formatting the response. Please try again.")
    
    def _fallback_response(self, message: str) -> dict:
        """Generate a fallback response when AI processing fails."""
        return {
            "intent": "other",
            "items": [],
            "quantities": [],
            "pickup_time": None,
            "meal_type": None,
            "discount_applied": False,
            "subtotal": 0,
            "discount_amount": 0,
            "total": 0,
            "confidence": "low",
            "language_detected": "en",
            "message_to_user": message,
            "needs_clarification": False,
            "clarification_question": None,
            "error": True
        }
    
    def clear_conversation(self, session_id: str) -> None:
        """Clear conversation history for a session."""
        if session_id in self.conversations:
            del self.conversations[session_id]
    
    async def detect_language(self, text: str) -> str:
        """
        Detect the language of the input text.
        Returns: "en", "hi", or "mr"
        """
        if not self.model:
            return "en"
        
        try:
            prompt = """Detect the language of this text. 
Reply with only one of: en (English), hi (Hindi), mr (Marathi)
Text: """ + text
            
            response = self.model.generate_content(prompt)
            detected = response.text.strip().lower()
            
            if detected in ["en", "hi", "mr"]:
                return detected
            elif "english" in detected:
                return "en"
            elif "hindi" in detected:
                return "hi"
            elif "marathi" in detected:
                return "mr"
            
            return "en"  # Default to English
            
        except Exception as e:
            logger.error(f"Language detection failed: {e}")
            return "en"


# Global service instance
gemini_service = GeminiService()
