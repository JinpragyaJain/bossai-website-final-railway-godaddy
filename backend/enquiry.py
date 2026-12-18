from datetime import datetime, timezone, timedelta
import uuid
from fastapi import APIRouter, BackgroundTasks, HTTPException, Request, status
from pydantic import BaseModel, EmailStr, Field, field_validator
from database import get_db_connection
from email_service import dispatch_enquiry_emails

router = APIRouter(prefix="/api", tags=["Enquiry"])

IST = timezone(timedelta(hours=5, minutes=30))


class EnquiryCreate(BaseModel):
    first_name: str = Field(..., min_length=1, max_length=100)
    last_name: str = Field(..., min_length=1, max_length=100)
    email: EmailStr
    country_code: str = Field(..., min_length=2, max_length=16)
    phone_number: str = Field(..., min_length=5, max_length=25)
    job_title: str = Field(..., min_length=1, max_length=150)
    company: str = Field(..., min_length=1, max_length=150)
    country: str = Field(..., min_length=2, max_length=100)
    pincode: str = Field(..., min_length=3, max_length=20)
    address: str | None = Field(default=None, max_length=500)
    inquiry_type: str = Field(..., min_length=2, max_length=100)
    comments: str = Field(..., min_length=2, max_length=4000)
    source_page: str | None = Field(default="/contact", max_length=255)
    website_hp: str | None = Field(default="")  # Honeypot anti-spam field

    @field_validator("first_name", "last_name", "job_title", "company", "country", "pincode", "inquiry_type", "comments")
    @classmethod
    def strip_required_text(cls, v: str) -> str:
        cleaned = v.strip()
        if not cleaned:
            raise ValueError("Field cannot be blank")
        return cleaned

    @field_validator("phone_number")
    @classmethod
    def validate_phone(cls, v: str) -> str:
        digits = "".join(ch for ch in v if ch.isdigit())
        if len(digits) < 6 or len(digits) > 15:
            raise ValueError("Phone number must contain 6 to 15 digits")
        return v.strip()


class EnquiryResponse(BaseModel):
    status: str
    reference_id: str
    message: str


@router.post("/enquiry", response_model=EnquiryResponse, status_code=status.HTTP_201_CREATED)
def submit_enquiry(payload: EnquiryCreate, request: Request, background_tasks: BackgroundTasks):
    # Silently drop bot submissions that fill the hidden honeypot field
    if payload.website_hp:
        return EnquiryResponse(
            status="received",
            reference_id="BOSS-OK",
            message="Thank you for filling out the form. We will reply within 1–2 business days.",
        )

    now_utc = datetime.now(timezone.utc)
    now_ist = now_utc.astimezone(IST)
    formatted_ist = now_ist.strftime("%Y-%m-%d %H:%M:%S IST")
    ref_id = f"BOSS-{now_ist.strftime('%Y%m%d')}-{uuid.uuid4().hex[:6].upper()}"

    forwarded_for = request.headers.get("x-forwarded-for")
    client_ip = forwarded_for.split(",")[0].strip() if forwarded_for else (request.client.host if request.client else "unknown")

    geo_country = request.headers.get("cf-ipcountry") or request.headers.get("x-vercel-ip-country") or ""
    geo_city = request.headers.get("x-vercel-ip-city") or ""
    inferred_location = ", ".join(part for part in [geo_city, geo_country] if part) or "Direct / Local"
    user_agent = request.headers.get("user-agent", "")[:500]
    clean_address = payload.address.strip() if payload.address and payload.address.strip() else None

    insert_sql = """
    INSERT INTO enquiries (
        reference_id, first_name, last_name, email, country_code, phone_number,
        job_title, company, country, pincode, address, inquiry_type, comments,
        submitted_at_utc, submitted_at_ist, client_ip, inferred_location, user_agent, source_page
    )
    VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
    RETURNING id;
    """

    try:
        with get_db_connection() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    insert_sql,
                    (
                        ref_id,
                        payload.first_name,
                        payload.last_name,
                        str(payload.email),
                        payload.country_code.strip(),
                        payload.phone_number,
                        payload.job_title,
                        payload.company,
                        payload.country,
                        payload.pincode,
                        clean_address,
                        payload.inquiry_type,
                        payload.comments,
                        now_utc,
                        formatted_ist,
                        client_ip,
                        inferred_location,
                        user_agent,
                        payload.source_page or "/contact",
                    ),
                )
            conn.commit()
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"Database error saving enquiry: {exc}")

    email_record = {
        "reference_id": ref_id,
        "first_name": payload.first_name,
        "last_name": payload.last_name,
        "email": str(payload.email),
        "country_code": payload.country_code.strip(),
        "phone_number": payload.phone_number,
        "job_title": payload.job_title,
        "company": payload.company,
        "country": payload.country,
        "pincode": payload.pincode,
        "address": clean_address,
        "inquiry_type": payload.inquiry_type,
        "comments": payload.comments,
        "submitted_at_utc": now_utc.strftime("%Y-%m-%d %H:%M:%S UTC"),
        "submitted_at_ist": formatted_ist,
        "client_ip": client_ip,
        "inferred_location": inferred_location,
        "source_page": payload.source_page or "/contact",
    }

    background_tasks.add_task(dispatch_enquiry_emails, email_record)

    return EnquiryResponse(
        status="created",
        reference_id=ref_id,
        message="Thank you for filling out the form. We will reply within 1–2 business days.",
    )