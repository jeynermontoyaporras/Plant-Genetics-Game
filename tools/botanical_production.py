"""Plan and review individual botanical sprites without contacting a paid API."""

import argparse
import fcntl
import hashlib
import json
import os
import shutil
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
STAGES = ("propagule", "sprout", "young", "adult")
STAGE_GUIDES = {
    "sprout": "A very small newly established plant with minimal true foliage or one new growing point. Show visibly fewer leaves and branches than a juvenile.",
    "young": "A naturally juvenile specimen with several newly grown leaves and clearly visible stems. Keep juvenile structure and avoid an adult crown.",
    "adult": "A mature specimen displaying the named variety's distinctive foliage, mature shape, and flowers when applicable.",
}
METHODS = {
    "monstera": ("nodal_cutting", "one rooted stem node with one small unfenestrated leaf and a visible cut end"),
    "adenium": ("seed", "one dry slender seed partially resting on the soil, without a stem or leaf"),
    "zz": ("division", "one small rhizome division with visible roots and a short emerging shoot"),
    "philodendron": ("nodal_cutting", "one short stem cutting with a visible node and one small newly rooted heart-shaped leaf"),
    "cactus": ("offset", "one small detached cactus offset or crested pup, visibly separate from a parent plant"),
    "coleus": ("stem_cutting", "one short rooted stem cutting with a single small opposite pair of toothed leaves"),
    "anthurium": ("division", "one small separated rooted crown with one young heart-shaped leaf and no flowers"),
}
BASE_FIELDS = {
    "monstera_1": "Glassy deep-green foliage without variegation, broadly fenestrated only on mature leaves",
    "monstera_2": "Cream constellation speckling against deep green, with scattered small cream patches",
    "monstera_3": "Golden yellow marbling and broad golden sectors on natural deep green, as in the approved Aurea references",
    "monstera_4": "Clean white sectors and occasional white half-moons against deep green",
    "adenium_1": "Pink five-petaled flowers and a swollen woody caudex, with glossy narrow leaves",
    "adenium_2": "Pure white five-petaled flowers with a subtle warm center and a gray caudex",
    "adenium_3": "Intense red five-petaled flowers and a sculptural caudex",
    "adenium_4": "Deep-purple layered double flowers and a strong woody caudex",
    "zz_1": "Glossy medium-green oval leaflets on upright mature stems",
    "zz_2": "Short compact stems with particularly tightly grouped small dark-green leaflets",
    "zz_3": "Raven cultivar, young growth green, mature leaflets dark purple-black",
    "zz_4": "Green and cream irregular variegation on glossy oval leaflets",
    "philodendron_1": "Natural deep-green glossy heart-shaped foliage on softly arching stems",
    "philodendron_2": "Heart-shaped leaves with vibrant lime-green central stripes",
    "philodendron_3": "Uniform bright lemon-green heart-shaped leaves with visible veins",
    "philodendron_4": "Pointed heart-shaped leaves with cream and silver central patterned stripes",
    "cactus_1": "Golden-stemmed elongated cluster dotted with fine golden spines",
    "cactus_2": "Elongated finger cactus with copper-colored spines on each mound",
    "cactus_3": "Green fan-like crested cactus with rows of short golden spines",
    "cactus_4": "Copper-spined crested cactus with a visibly folded fan shape",
    "coleus_verde": "Serrated natural green leaves with lightly lighter nerves",
    "coleus_lima": "Luminous chartreuse lime foliage, finely toothed leaf margins",
    "coleus_rojo": "Crimson red serrated leaves with dark margins and green new growth",
    "coleus_rosado": "Clear pink centers, deep plum pattern and light serrated margins",
    "anthurium_rojo": "Bright red waxy heart-shaped spathes with golden spadices and dark green leaves",
    "anthurium_blanco": "Ivory white spathes and pale golden spadices, glossy deep-green leaves",
    "anthurium_rosado": "Rose-pink spathes with warm golden spadices and glossy green leaves",
    "anthurium_negro": "Deep wine-black glossy spathes and dark green leaves",
}
HYBRID_FIELDS = {
    "anthurium_aurora": "Warm blush-and-cream glossy spathes", "anthurium_rubi": "Dark ruby glossy spathes",
    "anthurium_amatista": "Amethyst-purple spathes", "anthurium_esmeralda": "Brilliant emerald lime-green spathes",
    "coleus_tricolor": "Distinct green, cream and raspberry red leaf bands", "coleus_borgona": "Deep burgundy serrated leaves and paler veins",
    "coleus_dorado": "Golden leaves with narrow contrasting margins", "coleus_aurora": "Pink and green leaf sectors with dark centers",
}
ADENIUM = [
    ("Coral Aurora", "coral orange-pink flowers with a golden throat"),
    ("Marfil Rosado", "ivory-pink double flowers with soft rose edges"),
    ("Rubí Solar", "ruby red flowers with a golden star center"),
    ("Blanco Estrella", "white star-shaped flowers with deep pink tapered streaks"),
    ("Fucsia Imperial", "layered imperial fuchsia double flowers"),
    ("Bicolor Cereza", "cherry-red and white bicolor flowers"),
    ("Lavanda Real", "lavender double flowers with soft purple veins"),
    ("Púrpura Doble Nébula", "layered double flowers in deep violet"),
]
SPECIALS = {
    "coleus_tricolor_imperial": ("coleus", "Tricolor Imperial", "imperial pink, green and ivory serrated variegation"),
    "coleus_borgona_solar": ("coleus", "Borgoña Solar", "sunlit burgundy-orange leaf center with purple margins"),
    "coleus_dorado_aurora": ("coleus", "Dorado Aurora", "golden yellow and amber serrated leaves"),
    "coleus_fucsia_prisma": ("coleus", "Fucsia Prisma", "fuchsia radiating vein patterns on natural lime-to-plum leaves"),
}
LEGEND = {
    "legend_monstera": ("monstera", "Constelación Fantasma", "star-like ivory and lavender variegation on dark fenestrated foliage"),
    "legend_adenium": ("adenium", "Eclipse Púrpura", "velvet-black purple flowers and vivid fuchsia glowing veins"),
    "legend_zz": ("zz", "Luna Variegada", "moon-ivory variegation and silvery purple tones on natural waxy leaves"),
    "legend_philodendron": ("philodendron", "Neón Espectral", "iridescent blue, violet and neon-green veins on heart-shaped foliage"),
    "legend_cactus": ("cactus", "Cristata Aurora", "iridescent pink and turquoise crested fan with golden spines"),
    "coleus_nebulosa_electrica": ("coleus", "Nebulosa Eléctrica", "galactic electric-blue and teal veins against violet leaves"),
    "coleus_corona_espectral": ("coleus", "Corona Espectral", "pink-lime iridescent irregular margins on deep purple leaves"),
    "anthurium_perla_galactica": ("anthurium", "Perla Galáctica", "pearlescent cream spathes with tiny blue-violet nebula speckles"),
    "anthurium_obsidiana_rosa": ("anthurium", "Obsidiana Rosa", "glossy obsidian-dark spathes with extraordinary hot pink streaks"),
}
STYLE = (
    "One original premium botanical game sprite, PNG RGBA, square 1024 × 1024 with real transparent background. "
    "Full silhouette centered, naturally detailed leaf veins, soft diffuse daylight from upper left, frontal slightly elevated camera, "
    "small low mound of loose soil, generous transparent safety margin on all sides. One plant only. "
    "No pot, label, border, text, watermark, props or cropped leaves. Semirealistic botanical illustration matching Plant Genetics Tycoon."
)

def variants():
    base = json.loads((ROOT / "catalog.json").read_text())["plants"]
    expansion = json.loads((ROOT / "expansion_v2.json").read_text())
    all_base = base + expansion["base"]
    species = {item["group"]: item["species"] for item in all_base}
    for item in all_base:
        group = item["group"]
        yield (item["id"], group, item["species"], item["name"], item["proposed_rarity"], BASE_FIELDS[item["id"]], [], True, False)
    for group, rule in expansion["crosses"].items():
        for item in rule["discoveries"]:
            rarity = "legendary" if item["id"] == "anthurium_esmeralda" else "determined_by_cross"
            yield (item["id"], group, species[group], item["name"], rarity, HYBRID_FIELDS[item["id"]], item["parents"], True, True)
    for index, (name, visual) in enumerate(ADENIUM):
        yield (f"adenium_visual_{index}", "adenium", species["adenium"], name, "determined_by_cross", visual, [], True, True)
    for collection, rarity in ((SPECIALS, "proposal"), (LEGEND, "legendary")):
        for identifier, (group, name, visual) in collection.items():
            in_game = identifier.startswith("legend_")
            yield (identifier, group, species[group], name, rarity, visual, [], in_game, group == "adenium" or not in_game)

def inventory():
    for identifier, group, species, name, rarity, appearance, parents, in_game, sexual in variants():
        method, starter = METHODS[group]
        for stage in STAGES:
            use_method = "seed" if stage == "propagule" and sexual else method
            shape = "one distinct seed on the soil, no emerging stem or leaf" if use_method == "seed" else starter
            detail = shape if stage == "propagule" else STAGE_GUIDES[stage]
            if stage == "propagule" and use_method == "seed":
                prompt = f"{STYLE} Subject: one tiny dormant detached seed of {species} lying on the soil. No plant, stem, leaf, flowers or visible germination."
            elif group in ("adenium", "anthurium") and stage in ("sprout", "young"):
                prompt = f"{STYLE} Subject: {species} in the early vegetative stage. {detail} Absolutely no blooms, flower buds, mature caudex or inflorescence."
            else:
                prompt = f"{STYLE} Subject: {species}, {name}. {appearance}. {detail}"
            relative = f"{group}/{identifier}/{stage}.png"
            yield {"id": identifier, "stage": stage, "species": species, "variety": name, "group": group,
                   "rarity": rarity, "method": use_method, "parents": parents, "in_game": in_game,
                   "stage_path": relative, "prompt": prompt}
        if sexual and method != "seed":
            yield {"id": identifier, "stage": f"propagule_{method}", "species": species, "variety": name, "group": group,
                   "rarity": rarity, "method": method, "parents": parents, "in_game": in_game,
                   "stage_path": f"{group}/{identifier}/propagule_{method}.png",
                   "prompt": f"{STYLE} Subject: {species}, {name}. {appearance}. Only {starter}."}

def save_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_suffix(".tmp")
    temporary.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n")
    temporary.replace(path)

def read_records(work):
    path = work / "review.json"
    return json.loads(path.read_text()) if path.exists() else {}

def record_key(entry):
    return f"{entry['id']}/{entry['stage']}"

def current_state(work):
    review = read_records(work)
    seen = {}
    manifest = []
    for entry in inventory():
        key = record_key(entry)
        original = work / "originals" / entry["stage_path"]
        optimized = work / "android" / entry["stage_path"]
        record = review.get(key, {})
        ready = original.is_file() and optimized.is_file()
        state = record.get("status", "pending") if ready else "pending"
        if record.get("status") == "error":
            state = "error"
        relative_old = ROOT / "art" / "sheets" / f"{entry['id']}_{entry['stage']}.png"
        asset = {**entry, "original": str(original.relative_to(work)) if original.is_file() else None,
                 "android": str(optimized.relative_to(work)) if optimized.is_file() else None,
                 "legacy": str(relative_old.relative_to(ROOT)) if relative_old.is_file() else None,
                 "dimensions": record.get("dimensions"), "anchor": record.get("anchor"),
                 "verification": state, "note": record.get("note"), "used_prompt": record.get("used_prompt")}
        if ready:
            digest = hashlib.sha256(optimized.read_bytes()).hexdigest()
            if digest in seen:
                asset["verification"] = "duplicate"
                asset["note"] = f"Idéntico a {seen[digest]}"
            else:
                seen[digest] = key
        manifest.append(asset)
    return manifest

def register(work, entry, source, prompt_file):
    review = read_records(work)
    key = record_key(entry)
    dst = work / "originals" / entry["stage_path"]
    optimized = work / "android" / entry["stage_path"]
    if review.get(key, {}).get("status") == "verified" and dst.is_file() and optimized.is_file():
        return
    with Image.open(source) as loaded:
        if loaded.format != "PNG" or "A" not in loaded.getbands():
            raise ValueError("El original debe ser PNG RGBA con transparencia real.")
        original = loaded.convert("RGBA")
    alpha = original.getchannel("A")
    if alpha.getextrema() != (0, 255) or min(original.size) < 1024:
        raise ValueError("Se requiere margen transparente, opacidad real y un mínimo de 1024 píxeles por lado.")
    bounds = alpha.point(lambda opacity: 255 if opacity > 30 else 0).getbbox()
    if bounds is None:
        raise ValueError("El PNG no tiene una planta visible.")
    if min(bounds[0], bounds[1], original.width - bounds[2], original.height - bounds[3]) < 4:
        raise ValueError("El arte toca el borde o su margen es insuficiente.")
    dst.parent.mkdir(parents=True, exist_ok=True)
    temporary = dst.with_suffix(".pending")
    temporary.unlink(missing_ok=True)
    try:
        os.link(source, temporary)
    except OSError:
        shutil.copyfile(source, temporary)
    temporary.replace(dst)
    tile = original.crop(bounds)
    tile.thumbnail((464, 464), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (512, 512))
    left, top = (512 - tile.width) // 2, 488 - tile.height
    canvas.alpha_composite(tile, (left, top))
    optimized.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(optimized, optimize=True)
    review[key] = {"status": "visual_review", "dimensions": {"original": original.size, "android": [512, 512]},
                   "anchor": [256, 488], "used_prompt": prompt_file.read_text() if prompt_file else entry["prompt"]}
    save_json(work / "review.json", review)

def plan(work):
    assets = current_state(work)
    counts = {key: sum(item["verification"] == key for item in assets)
              for key in ("verified", "pending", "visual_review", "rejected", "duplicate", "error")}
    save_json(work / "manifest.json", assets)
    save_json(work / "inventario.json", [{key: item[key] for key in
              ("id", "species", "variety", "group", "stage", "method", "in_game", "legacy", "verification")} for item in assets])
    save_json(work / "prompts.json", {record_key(item): item["used_prompt"] or item["prompt"] for item in assets})
    save_json(work / "seguimiento.json", {"total": len(assets), **counts, "percent": round(100 * counts["verified"] / len(assets), 2)})
    save_json(work / "pendientes.json", [item for item in assets if item["verification"] != "verified"])
    return counts

def proofs(work, only_pending=False):
    status = "visual_review" if only_pending else "verified"
    assets = [item for item in current_state(work)
              if item["android"] and item["verification"] == status]
    if not assets:
        return
    for name, bg, ink in (("claro", "#edf0dd", "#193728"), ("oscuro", "#193728", "#edf0dd")):
        sheet = Image.new("RGB", (800, ((len(assets) + 3) // 4) * 180), bg)
        draw = ImageDraw.Draw(sheet)
        for index, item in enumerate(assets):
            sprite = Image.open(work / item["android"]).convert("RGBA")
            sprite.thumbnail((190, 154), Image.Resampling.LANCZOS)
            x, y = (index % 4) * 200, (index // 4) * 180
            sheet.paste(sprite, (x + 5, y), sprite)
            draw.text((x + 5, y + 154), item["id"], fill=ink)
            draw.text((x + 5, y + 165), item["stage"], fill=ink)
        sheet.save(work / f"revision-{name}{'-pendiente' if only_pending else ''}.jpg", quality=91)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--work", type=Path, required=True)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("plan")
    commands.add_parser("proofs").add_argument("--pending", action="store_true")
    commands.add_parser("install")
    commands.add_parser("queue")
    for name in ("register", "verify", "reject", "error"):
        sub = commands.add_parser(name)
        sub.add_argument("id")
        sub.add_argument("stage")
        if name == "register":
            sub.add_argument("image", type=Path)
            sub.add_argument("--prompt-file", type=Path)
        else:
            sub.add_argument("note")
    args = parser.parse_args()
    work = args.work
    work.mkdir(parents=True, exist_ok=True)
    with (work / ".production-lock").open("w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        run(parser, args, work)

def run(parser, args, work):
    if args.command == "queue":
        print(json.dumps([{key: item[key] for key in ("id", "stage", "prompt")}
                          for item in current_state(work) if item["verification"] in ("pending", "error", "rejected")],
                         ensure_ascii=False))
        return
    if args.command == "proofs":
        proofs(work, args.pending)
    if args.command == "install":
        for item in current_state(work):
            if item["verification"] == "verified" and item["in_game"] and item["stage"] in STAGES:
                destination = ROOT / "art" / "production" / item["stage_path"]
                destination.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(work / item["android"], destination)
    if args.command not in {"plan", "proofs", "queue", "install"}:
        entry = next((entry for entry in inventory() if (entry["id"], entry["stage"]) == (args.id, args.stage)), None)
        if entry is None:
            parser.error("La variedad y etapa no existen en el inventario.")
        if args.command == "register":
            register(work, entry, args.image, args.prompt_file)
        else:
            records = read_records(work)
            key = record_key(entry)
            record = records.setdefault(key, {})
            if args.command == "verify" and record.get("status") not in ("visual_review", "verified"):
                parser.error("Registrá y validá técnicamente el PNG antes de verificarlo.")
            record.update(status={"verify": "verified", "reject": "rejected", "error": "error"}[args.command], note=args.note)
            save_json(work / "review.json", records)
    print(json.dumps(plan(work), ensure_ascii=False))

if __name__ == "__main__":
    main()
