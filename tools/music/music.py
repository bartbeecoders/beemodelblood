# Makes a piece of music or a song with GroovaMusic on this computer. BeeModel starts it, with the Python that tools/music.sh has put there.
#   music.py FOLDER OUT.wav SECONDS SEED WORDS [SUNG]
# FOLDER has GroovaMusic itself in code/ and its models in models/. SUNG: what is sung, with a / or a new line after each line, or nothing for music without singing.
# It says how far it is, as 0.35, and what went wrong is the last line that it complains.
import os
import sys

# So many pieces of sound it makes for a second.
RATE = 6.25
# About as long a part of a song is without singing, in seconds.
PART = 12


def lyrics_for(seconds, sung):
    lines = [line.strip() for line in sung.replace("/", "\n").splitlines()]
    while lines and not lines[0]:
        lines.pop(0)
    if not lines:
        return "\n\n".join(["[intro]"] + ["[inst]"] * max(1, round(seconds / PART) - 1) + ["[outro]"])
    text = "\n".join(lines).strip()
    # Whoever says nothing of the parts of the song sings all of it as a verse.
    return text if text.startswith("[") else f"[verse]\n{text}"


def main():
    folder, out, seconds, seed, words = sys.argv[1], sys.argv[2], float(sys.argv[3]), int(sys.argv[4]), sys.argv[5]
    sung = sys.argv[6] if len(sys.argv) > 6 else ""
    # Everything is on the disk: it must not fetch anything by itself, nor tell anybody.
    os.environ.update(HF_HUB_OFFLINE="1", TRANSFORMERS_OFFLINE="1", HF_HUB_DISABLE_TELEMETRY="1", DO_NOT_TRACK="1")
    sys.path.insert(0, os.path.join(folder, "code"))
    import pathlib

    import torch

    # What it has to keep at once goes on a graphics card with 8 GB free. Otherwise the processor does it.
    card = torch.cuda.is_available() and torch.cuda.mem_get_info()[0] >= 8 * 2**30
    if not card:
        # Putting it together anew for the processor takes longer than it saves.
        os.environ["TORCHDYNAMO_DISABLE"] = "1"
    from groova import Msvae
    from groova.config import GroovaConfig
    from groova.model.groova import GroovaModel

    if not card:
        # Few processors can do with halves.
        read = GroovaConfig.model_validate_json
        GroovaConfig.model_validate_json = lambda text: read(text).model_copy(update={"dtype": "float32"})
    model = GroovaModel.from_pretrained(pathlib.Path(folder, "models"), "cuda" if card else "cpu")
    most = max(20, round(seconds * RATE))
    done = [0]

    def tell(*_):
        done[0] += 1
        if done[0] % 5 == 0:
            print(f"{done[0] / most * 0.95:.2f}", flush=True)

    model.feat_decoder.register_forward_hook(tell)
    # A song may end when it is over, and other music not long before it is asked to.
    sound = model.generate(target_lyrics=lyrics_for(seconds, sung), natural_prompt=words, seed=seed, max_len=most, min_len=10 if sung.strip() else int(most * 0.9))
    Msvae(Msvae.encode(sound, normalize=True)).save(out + ".part")
    os.replace(out + ".part", out)


if __name__ == "__main__":
    try:
        main()
    except Exception as e:
        print(f"{e}".strip().splitlines()[0] if f"{e}".strip() else type(e).__name__, file=sys.stderr, flush=True)
        sys.exit(1)
