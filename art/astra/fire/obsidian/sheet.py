"""Join six full Reveal screens. With --capture, also take the studio portrait."""
import argparse
from pathlib import Path
import subprocess
from PIL import Image

HERE = Path(__file__).resolve().parent
ASTRA = HERE.parents[1]
PROJECT = ASTRA.parents[1] / 'godot'
DEFAULT = Path.home() / 'Desktop/godot/Godot_v4.7.2-stable_win64_console.exe'
POSES = ['101:-8:9', '96:10:10', '731:-4:10', '23:-9:10', '132:-13:10', '56:-14:9']


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--capture', action='store_true')
    parser.add_argument('--godot', type=Path, default=DEFAULT)
    parser.add_argument('--source', type=Path, default=HERE / 'work/cards')
    parser.add_argument('--out', type=Path, default=ASTRA)
    args = parser.parse_args()
    source = args.source.resolve()
    args.out.mkdir(parents=True, exist_ok=True)
    if args.capture:
        source.mkdir(parents=True, exist_ok=True)
        subprocess.run([args.godot, '--path', PROJECT, '--single-window',
                        '--resolution', '390x844', '--audio-driver', 'Dummy',
                        '--max-fps', '60', '-s', HERE / 'cards.gd', '--',
                        'save=obsidian_gallery', 'quiet', 'area=0', 'reveal=4',
                        'astra=obsidian', f'dest={source}', 'list='+','.join(POSES)],
                       check=True)
        seed, yaw, pitch = POSES[-1].split(':')
        subprocess.run([args.godot, '--path', PROJECT, '--single-window',
                        '--resolution', '200x200', '--audio-driver', 'Dummy',
                        '--max-fps', '60', '-s', ASTRA / 'studio.gd', '--',
                        'obsidian', seed, args.out.resolve() / 'closeup_obsidian.png',
                        '1440', yaw, pitch, '1.0', 'portrait'], check=True)
    sheet = Image.new('RGB', (390 * len(POSES), 844))
    for i, pose in enumerate(POSES):
        with Image.open(source / (pose.replace(':', '_') + '.png')) as card:
            assert card.size == (390, 844)
            sheet.paste(card, (390 * i, 0))
    sheet.save(args.out / 'final_obsidian.png')


if __name__ == '__main__':
    main()
