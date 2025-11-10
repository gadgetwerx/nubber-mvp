#!/usr/bin/env python3
"""
Nubber CLI - Video summarization tool
"""

import argparse
import sys
from typing import Optional
from src.ingest.get_transcript import get_transcript  # type: ignore
from src.summarize.make_nub import make_nub  # type: ignore




def summarize_text(transcript: str, points: int, tone: str) -> str:
    """
    Generate summary from transcript.

    Args:
        transcript: Full transcript text
        points: Number of key points (1, 3, or 5)
        tone: Summary tone ("facts" or "auth")

    Returns:
        Formatted summary text
    """
    # TODO: Implement actual summarization logic
    summary_lines = [
        f"Summary ({points} key points, tone={tone}):",
        "",
    ]

    for i in range(1, points + 1):
        summary_lines.append(f"{i}. Mock key point #{i}")

    summary_lines.append("")
    summary_lines.append("---")
    summary_lines.append(f"Source transcript: {transcript[:50]}...")

    return "\n".join(summary_lines)


def save_output(summary: str, output_path: Optional[str] = None) -> str:
    """
    Save summary to file or return for stdout.

    Args:
        summary: Summary text to save
        output_path: Optional file path; if None, returns summary for stdout

    Returns:
        Path where saved or "stdout"
    """
    if output_path:
        with open(output_path, 'w', encoding='utf-8') as f:
            f.write(summary)
        return output_path
    else:
        print("\n" + summary)
        return "stdout"


def cmd_summarize(args: argparse.Namespace) -> int:
    """
    Execute the summarize subcommand.

    Args:
        args: Parsed command-line arguments

    Returns:
        Exit code (0 for success)
    """
    url = args.url
    points = args.points
    tone = args.tone
    output_path = args.output

    # Step 1: Fetch transcript
    print(f"[1] Fetching transcript for {url}")
    transcript_text, _meta = get_transcript(url)


    # Step 2: Generate summary
    print(f"[2] Generating summary ({points} key points, tone={tone})")
    summary = make_nub(transcript_text, points, tone)



    # Step 3: Save output
    destination = save_output(summary, output_path)
    print(f"[3] Done! Nub saved to {destination}")

    return 0


def create_parser() -> argparse.ArgumentParser:
    """
    Create and configure argument parser.

    Returns:
        Configured ArgumentParser instance
    """
    parser = argparse.ArgumentParser(
        prog='nubber',
        description='Nubber - Video summarization CLI',
        formatter_class=argparse.RawDescriptionHelpFormatter
    )

    subparsers = parser.add_subparsers(
        dest='command',
        help='Available commands',
        required=True
    )

    # Summarize subcommand
    summarize_parser = subparsers.add_parser(
        'summarize',
        help='Summarize a video URL'
    )

    summarize_parser.add_argument(
        'url',
        type=str,
        help='Video URL (YouTube, etc.)'
    )

    summarize_parser.add_argument(
        '--points',
        type=int,
        choices=[1, 3, 5],
        default=3,
        help='Number of key points (default: 3)'
    )

    summarize_parser.add_argument(
        '--tone',
        type=str,
        choices=['facts', 'auth'],
        default='facts',
        help='Summary tone: "facts" or "auth" (default: facts)'
    )

    summarize_parser.add_argument(
        '--output',
        type=str,
        default=None,
        help='Output file path (default: stdout)'
    )

    return parser


def main() -> int:
    """
    Main entry point.

    Returns:
        Exit code
    """
    parser = create_parser()

    try:
        args = parser.parse_args()

        # Route to appropriate subcommand handler
        if args.command == 'summarize':
            return cmd_summarize(args)
        else:
            # Should not reach here due to required=True
            parser.print_help()
            return 2

    except KeyboardInterrupt:
        print("\nInterrupted by user", file=sys.stderr)
        return 130
    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        return 1


if __name__ == '__main__':
    sys.exit(main())
