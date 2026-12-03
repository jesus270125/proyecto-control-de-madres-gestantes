"""Generate the offline pronunciation assets for the noncommercial Android preview."""

import argparse
import re
import unicodedata
from pathlib import Path

def audio_key(text):
    value = 5381
    for unit in text:
        value = (value * 33 + ord(unit)) % 4294967296
    return f"{value:x}"


def phrases(project):
    source = (project / "mobile/lib/quechua.dart").read_text(encoding="utf-8")
    catalog = source.split("const _catalog = r'''", 1)[1].split("'''", 1)[0]
    values = {row.split("|", 1)[1].replace(r"\n", "\n").strip()
              for row in catalog.strip().splitlines()}
    for name, key in (("_prefixes", r"'[^']+'"), ("_numbers", r"\d+"), ("_unitsAfterTens", r"\d+")):
        mapping = source.split(f"const {name} = {{", 1)[1].split("};", 1)[0]
        values.update(text.replace(r"\n", "\n").strip()
                      for text in re.findall(key + r": '([^']+)'", mapping))
    extras = source.split("..._unitsAfterTens.values,", 1)[1].split("};", 1)[0]
    values.update(re.findall(r"'([^']+)'", extras))
    return sorted(text for text in values if text)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("model", help="Local checkout of facebook/mms-tts-qve")
    args = parser.parse_args()
    project = Path(__file__).resolve().parent.parent
    destination = project / "mobile/assets/quechua"
    destination.mkdir(parents=True, exist_ok=True)
    utterances = phrases(project)
    missing = [p for p in utterances if not (destination / (audio_key(p) + ".mp3")).exists()]
    if len({audio_key(p) for p in utterances}) != len(utterances):
        raise ValueError("Duplicate audio identifiers")
    if not missing:
        return
    import lameenc
    import torch
    from transformers import AutoTokenizer, VitsModel

    torch.set_num_threads(min(torch.get_num_threads(), 4))
    tokenizer = AutoTokenizer.from_pretrained(args.model, local_files_only=True)
    model = VitsModel.from_pretrained(args.model, local_files_only=True).eval()
    torch.manual_seed(804)
    for index, phrase in enumerate(missing, start=1):
        clean = re.sub(r"[→←()¿¡·]", " ", phrase).replace("’", "'")
        clean = re.sub(r"\b113\b", "pachak chunka kimsayuq", clean)
        clean = "".join(ch for ch in unicodedata.normalize("NFKD", clean)
                        if not unicodedata.combining(ch) or ch == "\u0303")
        clean = unicodedata.normalize("NFC", clean)
        inputs = tokenizer(clean, return_tensors="pt")
        if inputs.input_ids.numel() < 2:
            raise ValueError(f"No se pudo tokenizar {phrase!r}")
        with torch.inference_mode():
            samples = model(**inputs).waveform[0].clamp(-1, 1)
        if samples.numel() < 500:
            raise ValueError(f"Empty audio for {phrase!r}")
        encoder = lameenc.Encoder()
        encoder.set_bit_rate(32)
        encoder.set_in_sample_rate(model.config.sampling_rate)
        encoder.set_channels(1)
        encoder.set_quality(3)
        pcm = (samples * 30000).to(torch.int16).numpy().tobytes()
        (destination / (audio_key(phrase) + ".mp3")).write_bytes(encoder.encode(pcm) + encoder.flush())
        if index % 20 == 0 or index == len(missing):
            print(f"{index}/{len(missing)}", flush=True)


if __name__ == "__main__":
    main()
