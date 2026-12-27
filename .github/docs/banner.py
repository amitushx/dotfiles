#!/usr/bin/env python3
"""Draws the README's banner, banner.png, beside this file.

Needs rsvg-convert (librsvg) and the Rubik font (ttf-rubik-vf).
"""

import subprocess
from pathlib import Path

WORD = ".dotfiles"
LINES = ["One command, and a new laptop feels like mine.", "Hyprland, zsh and kitty, in English and Hebrew."]

# Catppuccin Macchiato, the theme micro uses: peach, pink and blue across the word.
BACKGROUND = "#24273a"
TEXT = "#cad3f5"
FAINT = "#3f435c"
COLORS = [(0xF5, 0xA9, 0x7F), (0xF5, 0xBD, 0xE6), (0x8A, 0xAD, 0xF4)]

WIDTH, HEIGHT = 1280, 480
GAP = 30  # between the centers of two dots
LEFT, TOP = 10, 15  # center of the first dot
WORD_COLUMN, WORD_ROW = 3, 3
TEXT_ROWS = range(11, 14)
TEXT_COLUMNS = range(3, 28)

LETTERS = {
    ".": ["0", "0", "0", "0", "0", "0", "1"],
    "d": ["00001", "00001", "01101", "10011", "10001", "10001", "01111"],
    "o": ["00000", "00000", "01110", "10001", "10001", "10001", "01110"],
    "t": ["010", "010", "111", "010", "010", "010", "011"],
    "f": ["011", "010", "111", "010", "010", "010", "010"],
    "i": ["1", "0", "1", "1", "1", "1", "1"],
    "l": ["1", "1", "1", "1", "1", "1", "1"],
    "e": ["00000", "00000", "01110", "10001", "11111", "10000", "01111"],
    "s": ["00000", "00000", "01111", "10000", "01110", "00001", "11110"],
}


def color(position):
    """The word's color at a position from 0 (left) to 1 (right)."""
    start = min(int(position * 2), 1)
    mix = position * 2 - start
    return "#" + "".join(f"{round(a + (b - a) * mix):02x}" for a, b in zip(COLORS[start], COLORS[start + 1]))


def draw():
    word = ["0".join(LETTERS[letter][row] for letter in WORD) for row in range(7)]
    columns = len(word[0])
    shapes = []
    for row in range((HEIGHT - TOP) // GAP + 1):
        for column in range((WIDTH - LEFT) // GAP + 1):
            x, y = LEFT + column * GAP, TOP + row * GAP
            in_word = (row - WORD_ROW) in range(7) and (column - WORD_COLUMN) in range(columns)
            if in_word and word[row - WORD_ROW][column - WORD_COLUMN] == "1":
                shapes.append(f'<circle cx="{x}" cy="{y}" r="12" fill="{color((column - WORD_COLUMN) / (columns - 1))}"/>')
            elif not (row in TEXT_ROWS and column in TEXT_COLUMNS):
                shapes.append(f'<circle cx="{x}" cy="{y}" r="2.5" fill="{FAINT}"/>')
    for i, line in enumerate(LINES):
        shapes.append(f'<text x="88" y="{363 + i * 45}" font-family="Rubik" font-size="33" fill="{TEXT}">{line}</text>')
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {WIDTH} {HEIGHT}">'
        f'<rect width="{WIDTH}" height="{HEIGHT}" fill="{BACKGROUND}"/>{"".join(shapes)}</svg>'
    )


output = Path(__file__).with_name("banner.png")
subprocess.run(["rsvg-convert", "--width", str(WIDTH * 3 // 2), "--output", output], input=draw().encode(), check=True)
