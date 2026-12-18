import html
import logging
import os
import requests
from dotenv import load_dotenv
from database import get_db_connection

load_dotenv()
logger = logging.getLogger(__name__)

BREVO_API_URL = "https://api.brevo.com/v3/smtp/email"
BREVO_API_KEY = os.getenv("BREVO_API_KEY", "")
SENDER_NAME = os.getenv("BREVO_SENDER_NAME", "BossAI Team")
SENDER_EMAIL = os.getenv("BREVO_SENDER_EMAIL", "")
HR_EMAIL = os.getenv("HR_NOTIFICATION_EMAIL", "")


def _send_brevo_email(to_email: str, to_name: str, subject: str, html_content: str, reply_to: dict | None = None) -> bool:
    if not BREVO_API_KEY or not SENDER_EMAIL:
        logger.error("Brevo credentials missing in .env")
        return False

    headers = {
        "accept": "application/json",
        "api-key": BREVO_API_KEY,
        "content-type": "application/json",
    }
    payload = {
        "sender": {"name": SENDER_NAME, "email": SENDER_EMAIL},
        "to": [{"email": to_email, "name": to_name}],
        "subject": subject,
        "htmlContent": html_content,
    }
    if reply_to:
        payload["replyTo"] = reply_to

    try:
        response = requests.post(BREVO_API_URL, json=payload, headers=headers, timeout=15)
        if response.status_code in (200, 201, 202):
            return True
        logger.error("Brevo API error (%s): %s", response.status_code, response.text)
        return False
    except requests.RequestException as exc:
        logger.exception("Brevo request failed: %s", exc)
        return False


def dispatch_enquiry_emails(record: dict) -> None:
    """Background task: sends user acknowledgement + full HR copy, then updates Neon status."""
    safe = {k: html.escape(str(v or "—")) for k, v in record.items()}
    full_name = f"{safe['first_name']} {safe['last_name']}"

    # 1. User Acknowledgement Email (modeled on your clean dark/enterprise confirmation screenshot)
    user_html = f"""
    <!DOCTYPE html>
    <html>
    <body style="margin:0;padding:0;background-color:#0f1115;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#ffffff;">
      <table width="100%" cellpadding="0" cellspacing="0" style="background-color:#0f1115;padding:32px 16px;">
        <tr>
          <td align="center">
            <table width="600" cellpadding="0" cellspacing="0" style="max-width:600px;width:100%;background-color:#161920;border-radius:8px;overflow:hidden;border:1px solid #262b36;">
              <tr>
                <td style="background-color:#ffffff;padding:20px 28px;border-bottom:3px solid #e06319;">
                  <table width="100%" cellpadding="0" cellspacing="0">
                    <tr>
                      <td style="font-size:22px;font-weight:700;color:#111827;letter-spacing:-0.5px;">BossAI</td>
                      <td align="right" style="font-size:12px;color:#4b5563;">Lifesciences &amp; Biopharma AI</td>
                    </tr>
                  </table>
                </td>
              </tr>
              <tr>
                <td style="padding:36px 28px 28px 28px;font-size:16px;line-height:1.6;color:#f3f4f6;">
                  <p style="margin:0 0 20px 0;">Hi {safe['first_name']},</p>
                  <p style="margin:0 0 20px 0;">
                    Thanks for reaching out. We’re identifying the best person on our team to respond.
                    We’ll be in touch within <strong>one to two business days</strong>.
                  </p>
                  <p style="margin:0 0 24px 0;font-size:14px;color:#9ca3af;">
                    Reference ID: <strong style="color:#ffffff;">{safe['reference_id']}</strong> &bull; Topic: {safe['inquiry_type']}
                  </p>
                  <p style="margin:0;">Best,<br><strong>BossAI Team</strong></p>
                </td>
              </tr>
              <tr>
                <td style="background-color:#262930;padding:20px 28px;text-align:center;font-size:12px;color:#9ca3af;line-height:1.6;">
                  <p style="margin:0 0 6px 0;">This is an automated confirmation of your enquiry submitted on {safe['submitted_at_ist']}.</p>
                  <p style="margin:0;">&copy; 2026 BossAI. All Rights Reserved.</p>
                </td>
              </tr>
            </table>
          </td>
        </tr>
      </table>
    </body>
    </html>
    """

    ack_ok = _send_brevo_email(
        to_email=record["email"],
        to_name=f"{record['first_name']} {record['last_name']}",
        subject=f"Great to hear from you [{record['reference_id']}]",
        html_content=user_html,
        reply_to={"email": HR_EMAIL, "name": "BossAI Team"} if HR_EMAIL else None,
    )

    # 2. HR / Company Full-Details Notification Email
    hr_html = f"""
    <!DOCTYPE html>
    <html>
    <body style="font-family:Arial,sans-serif;color:#111827;line-height:1.5;padding:20px;">
      <h2 style="margin-bottom:4px;color:#111827;">New Website Enquiry ({safe['reference_id']})</h2>
      <p style="margin-top:0;color:#4b5563;font-size:13px;">Submitted at: {safe['submitted_at_ist']} (UTC: {safe['submitted_at_utc']})</p>
      <table cellpadding="8" cellspacing="0" border="1" style="border-collapse:collapse;border-color:#d1d5db;width:100%;max-width:680px;font-size:14px;">
        <tr style="background:#f9fafb;"><th align="left" width="32%">Reference ID</th><td>{safe['reference_id']}</td></tr>
        <tr><th align="left">Full Name</th><td>{full_name}</td></tr>
        <tr style="background:#f9fafb;"><th align="left">Work Email</th><td><a href="mailto:{safe['email']}">{safe['email']}</a></td></tr>
        <tr><th align="left">Contact Number</th><td>{safe['country_code']} {safe['phone_number']}</td></tr>
        <tr style="background:#f9fafb;"><th align="left">Job Title</th><td>{safe['job_title']}</td></tr>
        <tr><th align="left">Company</th><td>{safe['company']}</td></tr>
        <tr style="background:#f9fafb;"><th align="left">Country</th><td>{safe['country']}</td></tr>
        <tr><th align="left">Pincode / Postal Code</th><td>{safe['pincode']}</td></tr>
        <tr style="background:#f9fafb;"><th align="left">Address</th><td>{safe['address']}</td></tr>
        <tr><th align="left">How Can We Help?</th><td><strong>{safe['inquiry_type']}</strong></td></tr>
        <tr style="background:#f9fafb;"><th align="left">Comments</th><td style="white-space:pre-wrap;">{safe['comments']}</td></tr>
        <tr><th align="left">Client IP / Geo</th><td>{safe['client_ip']} ({safe['inferred_location']})</td></tr>
        <tr style="background:#f9fafb;"><th align="left">Source Page</th><td>{safe['source_page']}</td></tr>
      </table>
    </body>
    </html>
    """

    hr_ok = False
    if HR_EMAIL:
        hr_ok = _send_brevo_email(
            to_email=HR_EMAIL,
            to_name="BossAI HR & Operations",
            subject=f"[{record['inquiry_type']}] New Enquiry from {record['first_name']} {record['last_name']} ({record['company']})",
            html_content=hr_html,
            reply_to={"email": record["email"], "name": f"{record['first_name']} {record['last_name']}"},
        )

    # Update delivery flags in Neon
    try:
        with get_db_connection() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    "UPDATE enquiries SET email_ack_sent = %s, hr_notified = %s WHERE reference_id = %s",
                    (ack_ok, hr_ok, record["reference_id"]),
                )
            conn.commit()
    except Exception as exc:
        logger.exception("Failed updating email status in Neon: %s", exc)