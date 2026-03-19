import json
import os

import google.generativeai as genai
from dotenv import load_dotenv

load_dotenv()

_configured = False


def _ensure_configured():
    global _configured
    if not _configured:
        genai.configure(api_key=os.getenv("GEMINI_API_KEY"))
        _configured = True


async def call_llm(system_prompt: str, user_prompt: str) -> str:
    """LLM을 호출하여 텍스트 응답을 반환합니다."""
    _ensure_configured()
    model = genai.GenerativeModel(
        "gemini-2.0-flash",
        system_instruction=system_prompt,
    )
    response = await model.generate_content_async(
        user_prompt,
        generation_config=genai.GenerationConfig(max_output_tokens=2048),
    )
    return response.text


async def call_llm_json(system_prompt: str, user_prompt: str) -> dict:
    """LLM을 호출하여 JSON 응답을 파싱하여 반환합니다."""
    raw = await call_llm(system_prompt, user_prompt)
    # JSON 블록 추출 (```json ... ``` 또는 순수 JSON)
    if "```json" in raw:
        raw = raw.split("```json")[1].split("```")[0]
    elif "```" in raw:
        raw = raw.split("```")[1].split("```")[0]
    return json.loads(raw.strip())
