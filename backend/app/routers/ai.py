"""
AI Chat API Router

Endpoints for Gemini AI integration:
- POST /ai/chat - Process a customer message
- POST /ai/voice - Process transcribed voice input
- DELETE /ai/session/{session_id} - Clear conversation history
"""

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from pydantic import BaseModel, Field
from typing import Optional

from ..database import get_db
from ..models.menu import MenuItem
from ..services.gemini_service import gemini_service
from ..config import settings

router = APIRouter(prefix="/ai", tags=["AI"])


class ChatRequest(BaseModel):
    """Request body for chat endpoint."""
    message: str = Field(..., min_length=1, max_length=1000)
    session_id: Optional[str] = Field(default="default", description="Session ID for conversation continuity")
    language: Optional[str] = Field(default="auto", pattern="^(auto|en|hi|mr)$")


class ChatResponse(BaseModel):
    """Response from AI chat endpoint."""
    intent: str
    items: list[str]
    quantities: list[int]
    portion_types: list[str] = Field(default_factory=list, description="Portion type for each item: 'full' or 'half'")
    pickup_time: Optional[str]
    meal_type: Optional[str]
    discount_applied: bool
    subtotal: float
    discount_amount: float
    total: float
    confidence: str
    language_detected: str
    message_to_user: str
    needs_clarification: bool
    clarification_question: Optional[str]
    order_ready: bool = Field(description="True if order is confirmed and ready to submit")


class VoiceRequest(BaseModel):
    """Request body for voice input endpoint."""
    transcribed_text: str = Field(..., min_length=1, max_length=1000)
    session_id: Optional[str] = Field(default="default")


@router.post("/chat", response_model=ChatResponse)
async def process_chat(
    request: ChatRequest,
    db: AsyncSession = Depends(get_db)
):
    """
    Process a customer message and return AI response.
    
    Flow:
    1. Get current menu with availability
    2. Send to Gemini with context
    3. Parse structured response
    4. Return to customer app
    
    The response includes:
    - Parsed order items (if any)
    - Calculated totals with discounts
    - User-friendly message in their language
    - Clarification questions if needed
    """
    # Get current menu for context
    result = await db.execute(
        select(MenuItem).where(MenuItem.is_available == True)
    )
    menu_items = result.scalars().all()
    
    # Convert to dict format for prompt (include half_price for half portions)
    menu_data = [
        {
            "name_en": item.name_en,
            "name_hi": item.name_hi,
            "name_mr": item.name_mr,
            "description_en": item.description_en,
            "price": item.price,
            "half_price": item.half_price,  # Include half price for AI
            "available_quantity": item.available_quantity,
            "meal_type": item.meal_type
        }
        for item in menu_items
    ]
    
    # Process with Gemini
    ai_response = await gemini_service.process_message(
        message=request.message,
        menu_items=menu_data,
        session_id=request.session_id
    )
    
    # Determine if order is ready to submit
    # Order is ready if: has items, has pickup time, high confidence, no clarification needed
    order_ready = (
        ai_response.get("intent") == "order" and
        len(ai_response.get("items", [])) > 0 and
        ai_response.get("pickup_time") is not None and
        ai_response.get("confidence") == "high" and
        not ai_response.get("needs_clarification", False)
    )
    
    return ChatResponse(
        intent=ai_response.get("intent", "other"),
        items=ai_response.get("items", []),
        quantities=ai_response.get("quantities", []),
        portion_types=ai_response.get("portion_types", []),
        pickup_time=ai_response.get("pickup_time"),
        meal_type=ai_response.get("meal_type"),
        discount_applied=ai_response.get("discount_applied", False),
        subtotal=ai_response.get("subtotal", 0),
        discount_amount=ai_response.get("discount_amount", 0),
        total=ai_response.get("total", 0),
        confidence=ai_response.get("confidence", "low"),
        language_detected=ai_response.get("language_detected", "en"),
        message_to_user=ai_response.get("message_to_user", ""),
        needs_clarification=ai_response.get("needs_clarification", False),
        clarification_question=ai_response.get("clarification_question"),
        order_ready=order_ready
    )


@router.post("/voice", response_model=ChatResponse)
async def process_voice(
    request: VoiceRequest,
    db: AsyncSession = Depends(get_db)
):
    """
    Process transcribed voice input.
    
    This is called after the Flutter app uses speech-to-text.
    Same processing as /chat but tagged as voice input.
    """
    # Reuse chat processing
    chat_request = ChatRequest(
        message=request.transcribed_text,
        session_id=request.session_id
    )
    
    return await process_chat(chat_request, db)


@router.delete("/session/{session_id}")
async def clear_session(session_id: str):
    """
    Clear conversation history for a session.
    
    Call this when starting a new order conversation.
    """
    gemini_service.clear_conversation(session_id)
    return {"message": "Session cleared", "session_id": session_id}


@router.get("/status")
async def get_ai_status():
    """
    Check AI service status.
    
    Returns whether Gemini is configured and operational.
    """
    is_configured = settings.gemini_api_key is not None
    is_operational = gemini_service.model is not None
    
    return {
        "configured": is_configured,
        "operational": is_operational,
        "model": "gemini-3-flash-preview" if is_operational else None,
        "message": "AI service ready" if is_operational else "API key not configured"
    }
