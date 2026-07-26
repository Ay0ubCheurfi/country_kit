#!/usr/bin/env python3
"""Generates lib/src/data/countries_data.dart and lib/l10n/<lang>.dart.

Sources:
  - https://raw.githubusercontent.com/mledoze/countries/master/countries.json (ODbL)
  - https://raw.githubusercontent.com/google/libphonenumber/master/resources/PhoneNumberMetadata.xml (Apache-2.0)
  - unicode-org/cldr-json (pinned tag CLDR_TAG, Unicode License) for the
    per-language country-name libraries under lib/l10n/

Usage: python3 tool/generate_data.py [--src-dir DIR]
Downloads sources next to this script unless already present (or in --src-dir).
"""

import argparse
import json
import os
import re
import sys
import urllib.request
import xml.etree.ElementTree as ET

COUNTRIES_URL = "https://raw.githubusercontent.com/mledoze/countries/master/countries.json"
PHONE_URL = "https://raw.githubusercontent.com/google/libphonenumber/master/resources/PhoneNumberMetadata.xml"

# Pinned so reruns are deterministic; bump deliberately.
CLDR_TAG = "47.0.0"
CLDR_URL = ("https://raw.githubusercontent.com/unicode-org/cldr-json/"
            + CLDR_TAG +
            "/cldr-json/cldr-localenames-full/main/{locale}/territories.json")

# Dart library name / register key -> CLDR locale id. One generated library
# per entry; apps import only the languages they render, the rest tree-shake
# away.
CLDR_LOCALES = {
    # Languages the pre-1.0 package bundled (from mledoze):
    "ar": "ar", "br": "br", "cs": "cs", "cy": "cy", "de": "de",
    "es": "es", "et": "et", "fa": "fa", "fi": "fi", "fr": "fr",
    "hr": "hr", "hu": "hu", "it": "it", "ja": "ja", "ko": "ko",
    "nl": "nl", "pl": "pl", "pt": "pt", "ru": "ru", "sk": "sk",
    "sr": "sr", "sv": "sv", "tr": "tr", "ur": "ur", "zh": "zh",
    # Additions:
    "az": "az", "bn": "bn", "da": "da", "el": "el", "fil": "fil",
    "he": "he", "hi": "hi", "id": "id", "ms": "ms", "nb": "nb",
    "ro": "ro", "sw": "sw", "th": "th", "uk": "uk", "vi": "vi",
}

# CLDR's standard names for these are unwieldy in a picker
# ('Hong Kong SAR China'); prefer the -alt-short variant when present.
PREFER_ALT_SHORT = {"HK", "MO", "PS"}

# Countries whose idd data doesn't reduce cleanly to one dial code.
DIAL_OVERRIDES = {"VA": "+379", "AX": "+358"}

# mledoze `region` -> Continent enum value in lib/src/continent.dart.
REGION_TO_CONTINENT = {
    "Africa": "africa",
    "Americas": "americas",
    "Antarctic": "antarctic",
    "Asia": "asia",
    "Europe": "europe",
    "Oceania": "oceania",
}


def fetch(url, dest):
    if not os.path.exists(dest):
        print(f"downloading {url}")
        urllib.request.urlretrieve(url, dest)
    return dest


def dial_code(c):
    cca2 = c["cca2"]
    if cca2 in DIAL_OVERRIDES:
        return DIAL_OVERRIDES[cca2]
    idd = c.get("idd") or {}
    root = idd.get("root") or ""
    suffixes = idd.get("suffixes") or []
    if not root:
        return None
    if len(suffixes) == 1:
        return root + suffixes[0]
    return root


def parse_possible_lengths(attr):
    """'7,[9-10]' -> (7, 10)"""
    if not attr:
        return None, None
    lo, hi = None, None
    for part in attr.split(","):
        part = part.strip()
        m = re.fullmatch(r"\[(\d+)-(\d+)\]", part)
        vals = (int(m.group(1)), int(m.group(2))) if m else (int(part), int(part))
        lo = vals[0] if lo is None else min(lo, vals[0])
        hi = vals[1] if hi is None else max(hi, vals[1])
    return lo, hi


def phone_metadata(xml_path):
    """alpha2 -> dict(example, mask, min, max)"""
    tree = ET.parse(xml_path)
    territories = [t for t in tree.getroot().iter("territory")
                   if t.get("id") and t.get("id").isalpha()]
    # Shared calling codes (+1 NANP, +39 VA, ...): formats live only on the
    # main territory for that code — fall back to it when a territory has none.
    main_by_code = {}
    for t in territories:
        cc = t.get("countryCode")
        if t.get("mainCountryForCode") == "true" or cc not in main_by_code:
            if t.find("availableFormats") is not None or t.get("mainCountryForCode") == "true":
                main_by_code.setdefault(cc, t)
                if t.get("mainCountryForCode") == "true":
                    main_by_code[cc] = t
    out = {}
    for terr in territories:
        cca2 = terr.get("id")
        mobile = terr.find("mobile")
        example = mobile.findtext("exampleNumber") if mobile is not None else None
        gd = terr.find("generalDesc")
        lo, hi = None, None
        if mobile is not None:
            pl = mobile.find("possibleLengths")
            if pl is not None:
                lo, hi = parse_possible_lengths(pl.get("national"))
        if lo is None and gd is not None:
            pl = gd.find("possibleLengths")
            if pl is not None:
                lo, hi = parse_possible_lengths(pl.get("national"))
        mask = None
        fmt_terr = terr
        if example:
            mask = derive_mask(terr, example)
            if mask is None:
                main = main_by_code.get(terr.get("countryCode"))
                if main is not None and main is not terr:
                    mask = derive_mask(main, example)
                    if mask is not None:
                        fmt_terr = main
            # Some formats insert literal digits (AR mobile "15"); a mask
            # whose slots don't match the example number is unusable.
            if mask is not None and mask.count("#") != len(example):
                mask = None
        # All usable formats, example-matching entry first so formats[0]
        # reproduces the old single-mask behavior exactly. Same mask text
        # can come from a *different* numberFormat whose leadingDigits
        # reject the example (KR), so the front entry must genuinely match
        # the example — otherwise synthesize a catch-all with the mask.
        formats = []
        if mask is not None:
            derived = derive_formats(fmt_terr)
            front = None
            for f in derived:
                if f[0] == mask and (f[1] is None or re.match(f[1], example)):
                    front = f
                    break
            if front is not None:
                derived.remove(front)
                formats = [front] + derived
            else:
                formats = [(mask, None)] + derived
        out[cca2] = {"example": example, "mask": mask, "min": lo, "max": hi,
                     "formats": formats}
    return out


def derive_mask(terr, example):
    fmts = terr.find("availableFormats")
    if fmts is None:
        return None
    for nf in fmts.iter("numberFormat"):
        pattern = (nf.get("pattern") or "").replace("\n", "").replace(" ", "")
        fmt = (nf.findtext("format") or "").strip()
        if not pattern or not fmt:
            continue
        leading_ok = True
        lds = [ld.text.replace("\n", "").replace(" ", "") for ld in nf.iter("leadingDigits") if ld.text]
        if lds:
            leading_ok = any(re.match(ld, example) for ld in lds)
        if not leading_ok:
            continue
        m = re.fullmatch(pattern, example)
        if not m:
            continue
        formatted = re.sub(r"\$(\d)", lambda g: m.group(int(g.group(1))) or "", fmt)
        return re.sub(r"\d", "#", formatted)
    return None


def _regex_digit_len(s):
    """Fixed count of digits the regex `s` matches, or None if variable.

    Covers the grammar libphonenumber patterns actually use: \\d, [classes],
    literal digits, {n} / {m,n} repetition, ? optionals, (…) / (?:…) groups
    and alternation. Anything else — or any variability — returns None, so
    the caller skips the format rather than emitting a wrong mask.
    """

    def split_top(seq):
        parts, depth, start = [], 0, 0
        for j, ch in enumerate(seq):
            if ch == "(":
                depth += 1
            elif ch == ")":
                depth -= 1
            elif ch == "|" and depth == 0:
                parts.append(seq[start:j])
                start = j + 1
        parts.append(seq[start:])
        return parts

    def seq_len(seq):
        branches = split_top(seq)
        if len(branches) > 1:
            lens = {seq_len(b) for b in branches}
            return lens.pop() if len(lens) == 1 and None not in lens else None
        total, j, n = 0, 0, len(seq)
        while j < n:
            ch = seq[j]
            if ch == "\\" and j + 1 < n and seq[j + 1] == "d":
                base, j = 1, j + 2
            elif ch == "[":
                end = seq.find("]", j)
                if end == -1:
                    return None
                base, j = 1, end + 1
            elif ch.isdigit():
                base, j = 1, j + 1
            elif ch == "(":
                depth, k = 1, j + 1
                while k < n and depth:
                    if seq[k] == "(":
                        depth += 1
                    elif seq[k] == ")":
                        depth -= 1
                    k += 1
                if depth:
                    return None
                body = seq[j + 1:k - 1]
                if body.startswith("?:"):
                    body = body[2:]
                base = seq_len(body)
                if base is None:
                    return None
                j = k
            else:
                return None
            if j < n and seq[j] == "{":
                end = seq.find("}", j)
                if end == -1:
                    return None
                rep = seq[j + 1:end]
                j = end + 1
                if "," in rep:
                    lo, hi = rep.split(",", 1)
                    if lo != hi:
                        return None
                base *= int(rep.split(",")[0])
            elif j < n and seq[j] == "?":
                return None
            total += base
        return total

    return seq_len(s)


def group_lengths(pattern):
    """Fixed digit length of each top-level capturing group, None if variable."""
    lengths, i, n = [], 0, len(pattern)
    while i < n:
        if pattern[i] == "(" and not pattern[i:].startswith("(?:"):
            depth, k = 1, i + 1
            while k < n and depth:
                if pattern[k] == "(":
                    depth += 1
                elif pattern[k] == ")":
                    depth -= 1
                k += 1
            if depth:
                return []
            body = pattern[i + 1:k - 1]
            lengths.append(_regex_digit_len(body))
            i = k
        else:
            i += 1
    return lengths


def derive_formats(terr):
    """Ordered [(mask, leading_digits_or_None)] of every usable numberFormat."""
    fmts = terr.find("availableFormats")
    if fmts is None:
        return []
    out = []
    for nf in fmts.iter("numberFormat"):
        pattern = (nf.get("pattern") or "").replace("\n", "").replace(" ", "")
        fmt = (nf.findtext("format") or "").strip()
        if not pattern or not fmt:
            continue
        # Formats inserting literal digits (AR mobile '15') would produce a
        # mask whose '#' slots don't match the real number: skip.
        if re.search(r"\d", re.sub(r"\$\d", "", fmt)):
            continue
        lengths = group_lengths(pattern)
        refs = [int(g) for g in re.findall(r"\$(\d)", fmt)]
        if any(i > len(lengths) or lengths[i - 1] is None for i in refs):
            continue  # variable-length group: mask would be a guess
        lds = [ld.text.replace("\n", "").replace(" ", "")
               for ld in nf.iter("leadingDigits") if ld.text]
        mask = re.sub(r"\$(\d)", lambda m: "#" * lengths[int(m.group(1)) - 1], fmt)
        entry = (mask, lds[-1] if lds else None)  # last element: AYTF convention
        if entry not in out:
            out.append(entry)
    return out


def cldr_names(locale, path, alpha2_set):
    """alpha2 -> localized name for one CLDR locale file."""
    with open(path) as f:
        terr = json.load(f)["main"][locale]["localeDisplayNames"]["territories"]
    out = {}
    for code in sorted(alpha2_set):
        name = terr.get(code)
        if code in PREFER_ALT_SHORT:
            name = terr.get(code + "-alt-short") or name
        # CLDR echoes the code itself when a name is missing.
        if name and name != code:
            out[code] = name
    return out


def write_l10n(l10n_dir, key, locale, names):
    """Writes lib/l10n/<key>.dart with the const map + register function."""
    # 'fil' -> 'Fil', 'sr' -> 'Sr' for the identifier suffix.
    suffix = key.capitalize()
    items = ",\n  ".join(f"{dstr(k)}: {dstr(v)}" for k, v in sorted(names.items()))
    with open(os.path.join(l10n_dir, f"{key}.dart"), "w") as f:
        f.write("// GENERATED by tool/generate_data.py — do not edit by hand.\n")
        f.write(f"// Data: CLDR {CLDR_TAG} (unicode-org/cldr-json, Unicode License),\n")
        f.write(f"// locale '{locale}'.\n")
        f.write("import '../country_kit.dart';\n\n")
        f.write(f"/// Country names in `{locale}`, keyed by ISO 3166-1 alpha-2 code.\n")
        f.write(f"const Map<String, String> countryNames{suffix} = {{\n  {items},\n}};\n\n")
        f.write(f"/// Registers the `{locale}` names with [Countries] so\n")
        f.write(f"/// `nameIn('{key}')` and `Countries.search` can use them.\n")
        f.write(f"void registerCountryNames{suffix}() =>\n")
        f.write(f"    Countries.registerTranslations('{key}', countryNames{suffix});\n")


def dstr(s):
    if s is None:
        return "null"
    s = s.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$").replace("\n", " ")
    return f"'{s}'"


def dcontinent(region):
    """Emits a Continent enum reference, e.g. `Continent.africa`.

    Unlike dstr() the result must not be quoted. Fails loudly rather than
    defaulting: a new upstream region must be added to Continent by hand,
    never silently bucketed into an existing one.
    """
    key = REGION_TO_CONTINENT.get(region)
    if key is None:
        raise SystemExit(
            f"unknown region {region!r} — add it to REGION_TO_CONTINENT and Continent")
    return f"Continent.{key}"


DEFAULT_OUT = os.path.join(
    os.path.dirname(os.path.abspath(__file__)), "..", "lib", "src", "data", "countries_data.dart")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src-dir", default=os.path.dirname(os.path.abspath(__file__)))
    ap.add_argument("--out", default=DEFAULT_OUT,
                    help="where to write the generated Dart (use a scratch path to dry-run)")
    args = ap.parse_args()

    countries_json = fetch(COUNTRIES_URL, os.path.join(args.src_dir, "countries.json"))
    phone_xml = fetch(PHONE_URL, os.path.join(args.src_dir, "PhoneNumberMetadata.xml"))

    with open(countries_json) as f:
        countries = json.load(f)
    phones = phone_metadata(phone_xml)

    countries.sort(key=lambda c: c["name"]["common"])

    entries = []
    for c in countries:
        cca2 = c["cca2"]
        native = None
        natives = (c["name"].get("native") or {})
        if natives:
            native = next(iter(natives.values())).get("common")
        currencies = c.get("currencies") or {}
        cur_code = cur_name = cur_symbol = None
        if currencies:
            cur_code = next(iter(currencies))
            cur = currencies[cur_code]
            cur_name = cur.get("name")
            cur_symbol = cur.get("symbol")
        capital = (c.get("capital") or [None])[0]
        languages = list((c.get("languages") or {}).values())
        ph = phones.get(cca2, {})

        langs = ", ".join(dstr(l) for l in languages)
        fmt_items = []
        for fmask, flead in ph.get("formats") or []:
            if flead is None:
                fmt_items.append(f"PhoneFormat(mask: {dstr(fmask)})")
            else:
                fmt_items.append(
                    f"PhoneFormat(mask: {dstr(fmask)}, leadingDigits: {dstr(flead)})")
        # kCountries is one const literal, so the inner list is already const.
        fmts = "[" + ", ".join(fmt_items) + "]"
        entries.append(f"""  Country(
    name: {dstr(c['name']['common'])},
    officialName: {dstr(c['name']['official'])},
    nativeName: {dstr(native)},
    alpha2: {dstr(cca2)},
    alpha3: {dstr(c['cca3'])},
    numericCode: {dstr(c.get('ccn3') or None)},
    dialCode: {dstr(dial_code(c))},
    currencyCode: {dstr(cur_code)},
    currencyName: {dstr(cur_name)},
    currencySymbol: {dstr(cur_symbol)},
    continent: {dcontinent(c.get('region'))},
    subregion: {dstr(c.get('subregion') or None)},
    capital: {dstr(capital)},
    languages: [{langs}],
    phoneExample: {dstr(ph.get('example'))},
    phoneFormats: {fmts},
    phoneMinLength: {ph.get('min') if ph.get('min') is not None else 'null'},
    phoneMaxLength: {ph.get('max') if ph.get('max') is not None else 'null'},
  )""")

    out_path = args.out
    with open(out_path, "w") as f:
        f.write("// GENERATED by tool/generate_data.py — do not edit by hand.\n")
        f.write("// Data: github.com/mledoze/countries (ODbL) +\n")
        f.write("// github.com/google/libphonenumber (Apache-2.0).\n")
        f.write("import '../continent.dart';\n")
        f.write("import '../country.dart';\n")
        f.write("import '../phone_format.dart';\n\n")
        f.write("/// All ISO 3166-1 countries, sorted by English common name.\n")
        f.write("const List<Country> kCountries = [\n")
        f.write(",\n".join(entries))
        f.write(",\n];\n")
    print(f"wrote {len(entries)} countries to {os.path.normpath(out_path)}")

    # Per-language name libraries from CLDR.
    l10n_dir = os.path.join(
        os.path.dirname(os.path.abspath(out_path)), "..", "..", "l10n")
    l10n_dir = os.path.normpath(l10n_dir)
    os.makedirs(l10n_dir, exist_ok=True)
    cldr_dir = os.path.join(args.src_dir, "cldr")
    os.makedirs(cldr_dir, exist_ok=True)
    alpha2_set = {c["cca2"] for c in countries}
    for key in sorted(CLDR_LOCALES):
        locale = CLDR_LOCALES[key]
        path = fetch(CLDR_URL.format(locale=locale),
                     os.path.join(cldr_dir, f"{locale}.json"))
        names = cldr_names(locale, path, alpha2_set)
        write_l10n(l10n_dir, key, locale, names)
        print(f"l10n {key}: {len(names)} names")
    stale = [f for f in os.listdir(l10n_dir)
             if f.endswith(".dart") and f[:-5] not in CLDR_LOCALES]
    for f in stale:
        os.remove(os.path.join(l10n_dir, f))
        print(f"removed stale l10n/{f}")

    missing_dial = [c["cca2"] for c in countries if not dial_code(c)]
    weird_dial = [f"{c['cca2']}={dial_code(c)}" for c in countries
                  if dial_code(c) and not re.fullmatch(r"\+\d{1,4}", dial_code(c))]
    print("no dial code:", missing_dial)
    if weird_dial:
        print("SUSPECT dial codes:", weird_dial, file=sys.stderr)

    # Format diagnostics: formats[0] must reproduce the old phoneMask.
    multi = 0
    for c in countries:
        ph = phones.get(c["cca2"], {})
        fmts, mask, example = ph.get("formats") or [], ph.get("mask"), ph.get("example")
        if mask is not None:
            assert fmts and fmts[0][0] == mask, c["cca2"]
            if example:
                assert fmts[0][0].count("#") == len(example), c["cca2"]
        if len(fmts) > 1:
            multi += 1
        for _, lead in fmts:
            if lead is not None:
                re.compile(lead)  # raises on an unusable pattern
    print(f"multi-format countries: {multi}")


if __name__ == "__main__":
    main()
