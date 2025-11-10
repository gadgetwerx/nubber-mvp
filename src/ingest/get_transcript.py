#!/usr/bin/env python3
"""
Transcript ingestion module for Nubber CLI.
Fetches video transcripts from various sources.
"""

import sys
from typing import Tuple


def _is_youtube(url: str) -> bool:
    """
    Check if URL is a YouTube link.

    Args:
        url: Video URL to check

    Returns:
        True if URL contains "youtu", False otherwise
    """
    return "youtu" in url.lower()


def get_transcript(url: str) -> Tuple[str, dict]:
    """
    Fetch transcript from video URL.

    Args:
        url: Video URL (YouTube, Vimeo, etc.)

    Returns:
        Tuple of (transcript_text, metadata_dict)

    Note:
        Currently returns mock data. Will be replaced with actual API calls.
    """
    # Generate deterministic mock transcript based on URL
    is_yt = _is_youtube(url)
    platform = "YouTube" if is_yt else "video platform"

    mock_transcript = (
        f"This is a mock transcript for the {platform} video at {url}. "
        "In a production system, this would contain the actual spoken content "
        "from the video, including timestamps and speaker identification. "
        "The transcript would be fetched via the appropriate API (e.g., "
        "YouTube Data API, Whisper transcription, etc.). "
        "For now, this serves as a placeholder to demonstrate the data flow "
        "through the Nubber pipeline. Key topics might include: artificial "
        "intelligence, machine learning, software development, and emerging "
        "technologies in the developer ecosystem."
    )

    metadata = {
        "source": "mock",
        "video_url": url,
        "platform": platform,
        "is_youtube": is_yt
    }

    return mock_transcript, metadata


def main() -> int:
    """
    Demo entry point for testing transcript fetching.

    Returns:
        Exit code (0 for success, 1 for error)
    """
    if len(sys.argv) < 2:
        print("Usage: python src/ingest/get_transcript.py <url>", file=sys.stderr)
        return 1

    url = sys.argv[1]

    try:
        transcript, meta = get_transcript(url)

        # Print metadata
        print(f"[demo] source={meta['source']} url={meta['video_url']}")

        # Print first 80 characters of transcript
        preview = transcript[:80]
        if len(transcript) > 80:
            preview += "..."
        print(preview)

        return 0

    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
