
import json
import logging
import random
import time
from datetime import datetime, timezone

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s %(message)s",
)

logger = logging.getLogger("loki-practice")

request_id = 0

while True:
    request_id += 1

    duration_ms = random.randint(50, 1500)

    # Simulate successful, slow and failed requests.
    if duration_ms > 1200:
        level = "warning"
        status = 200
        logger.warning(
            "Slow request request_id=%s duration_ms=%s",
            request_id,
            duration_ms,
        )
    elif request_id % 10 == 0:
        level = "error"
        status = 500
        logger.error(
            "Request failed request_id=%s status=%s",
            request_id,
            status,
        )
    else:
        level = "info"
        status = 200
        logger.info(
            "Request completed request_id=%s status=%s duration_ms=%s",
            request_id,
            status,
            duration_ms,
        )

    # Emit a structured JSON log as a separate record.
    event = {
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "level": level,
        "request_id": request_id,
        "status": status,
        "duration_ms": duration_ms,
        "service": "loki-practice",
    }

    print(json.dumps(event), flush=True)

    time.sleep(5)
