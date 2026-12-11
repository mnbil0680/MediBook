import mysql.connector

from config import Config


def get_db_connection():
    return mysql.connector.connect(
        host=Config.DB_HOST,
        port=Config.DB_PORT,
        user=Config.DB_USER,
        password=Config.DB_PASSWORD,
        database=Config.DB_NAME,
    )


def serialize_notification(row):
    if row is None:
        return None

    sent_at = row["sent_at"]
    if hasattr(sent_at, "isoformat"):
        sent_at = sent_at.isoformat()

    return {
        "notification_id": row["notification_id"],
        "appointment_id": row["appointment_id"],
        "patient_id": row["patient_id"],
        "channel": row["channel"],
        "type": row["type"],
        "message": row["message"],
        "sent_at": sent_at,
    }


def insert_notifications(appointment_id, patient_id, notification_type, messages):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        for channel in ("EMAIL", "SMS"):
            cursor.execute(
                "INSERT INTO notification_log "
                "(appointment_id, patient_id, channel, `type`, message) "
                "VALUES (%s, %s, %s, %s, %s)",
                (
                    appointment_id,
                    patient_id,
                    channel,
                    notification_type,
                    messages[channel],
                ),
            )
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        cursor.close()
        conn.close()


def get_notification(notification_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute(
            "SELECT notification_id, appointment_id, patient_id, channel, `type`, "
            "message, sent_at FROM notification_log WHERE notification_id = %s",
            (notification_id,),
        )
        return serialize_notification(cursor.fetchone())
    finally:
        cursor.close()
        conn.close()


def list_notifications_for_appointment(appointment_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute(
            "SELECT notification_id, appointment_id, patient_id, channel, `type`, "
            "message, sent_at FROM notification_log WHERE appointment_id = %s "
            "ORDER BY sent_at ASC",
            (appointment_id,),
        )
        return [serialize_notification(row) for row in cursor.fetchall()]
    finally:
        cursor.close()
        conn.close()


def list_notifications_for_patient(patient_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute(
            "SELECT notification_id, appointment_id, patient_id, channel, `type`, "
            "message, sent_at FROM notification_log WHERE patient_id = %s "
            "ORDER BY sent_at DESC, notification_id DESC",
            (patient_id,),
        )
        return [serialize_notification(row) for row in cursor.fetchall()]
    finally:
        cursor.close()
        conn.close()
