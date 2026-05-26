import sys
import zlib
import re
import base64
import xml.etree.ElementTree as ET
from pathlib import Path

CE_BASE85_ALPHABET = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz!#$%()*+,-./:;=?@[]^_{}"
CE_BASE85_REVERSE = {c: i for i, c in enumerate(CE_BASE85_ALPHABET)}


def ce_base85_decode(data):
    Result = bytearray()
    Padding = (5 - len(data) % 5) % 5
    Padded = data + '0' * Padding
    for i in range(0, len(Padded), 5):
        Chunk = Padded[i:i + 5]
        Value = 0
        for c in Chunk:
            if c not in CE_BASE85_REVERSE:
                raise ValueError(f"Invalid CE Base85 character: {c!r}")
            Value = Value * 85 + CE_BASE85_REVERSE[c]
        for j in range(4):
            Result.append((Value >> (24 - j * 8)) & 0xFF)
    if Padding:
        Result = Result[:-Padding]
    return bytes(Result)


def ce_base85_encode(data):
    Padding = (4 - len(data) % 4) % 4
    Padded = data + b'\x00' * Padding
    Result = []
    for i in range(0, len(Padded), 4):
        Value = int.from_bytes(Padded[i:i + 4], 'big')
        Chunk = []
        for _ in range(5):
            Chunk.append(CE_BASE85_ALPHABET[Value % 85])
            Value //= 85
        Result.extend(reversed(Chunk))
    Encoded = ''.join(Result)
    if Padding:
        Encoded = Encoded[:-Padding]
    return Encoded


def decode_ct_file(CtPath, OutputPath=None):
    CtPath = Path(CtPath)
    if not OutputPath:
        OutputPath = CtPath.with_name(CtPath.stem + "_DECODIFIED" + CtPath.suffix)
    OutputPath = Path(OutputPath)

    if not CtPath.exists():
        print(f"[!] File not found: {CtPath}")
        return None

    Tree = ET.parse(CtPath)
    Root = Tree.getroot()

    FilesSection = Root.find('Files')
    if FilesSection is None:
        print("[!] No <Files> section found")
        return None

    DecodedFiles = {}
    for FileElem in FilesSection.findall('File'):
        FNameElem = FileElem.find('Filename')
        EncElem = FileElem.find('FileEncoding')
        ContentElem = FileElem.find('Content')

        if FNameElem is None or EncElem is None or ContentElem is None:
            continue

        Filename = FNameElem.text or ""
        Encoding = EncElem.text or ""
        EncodedData = ContentElem.text or ""

        if Encoding.lower() == 'ascii85':
            print(f"[*] Decoding: {Filename} ({len(EncodedData)} chars)")
            try:
                Raw = ce_base85_decode(EncodedData)
            except ValueError as e:
                print(f"    [!] Decode error: {e}")
                continue
            try:
                Decompressed = zlib.decompress(Raw, -15)
            except zlib.error:
                Decompressed = Raw
            DecodedFiles[Filename] = Decompressed
            print(f"    -> {len(Decompressed)} bytes decompressed")

            for LuaFind in Root.iter('LuaScript'):
                Script = LuaFind.find('Script')
                if Script is not None and Script.text:
                    if 'findTableFile' in Script.text and Filename in Script.text:
                        print(f"    -> Inlining into LuaScript (replacing findTableFile/load)")
                        LuaText = Decompressed.decode('latin-1', errors='replace')
                        InlineBlock = f"do\n{LuaText}\nend"
                        NewScript = Script.text
                        Pattern1 = rf'local\s+\w+\s*=\s*findTableFile\s*\(\s*[\'\"]{re.escape(Filename)}[\'\"]\s*\)\s*\n?\s*local\s+\w+\s*=\s*\w+:readString\(\s*\)\s*\n?\s*load\s*\(\s*\w+\s*\)\s*\(\s*\)\s*'
                        if re.search(Pattern1, NewScript):
                            NewScript = re.sub(Pattern1, InlineBlock + '\n', NewScript)
                        else:
                            Pattern2 = rf'findTableFile\s*\(\s*[\'\"]{re.escape(Filename)}[\'\"]\s*\).*?load\s*\([^)]*\)\s*\(\s*\)'
                            if re.search(Pattern2, NewScript, re.DOTALL):
                                NewScript = re.sub(Pattern2, InlineBlock, NewScript, flags=re.DOTALL)
                            else:
                                NewScript = NewScript.replace(
                                    f"findTableFile('{Filename}')",
                                    f"-- INLINED: {Filename}\n{InlineBlock}"
                                )
                        Script.text = NewScript
                        break

    if FilesSection is not None:
        for Fe in list(FilesSection.findall('File')):
            FilesSection.remove(Fe)
        if len(list(FilesSection)) == 0:
            Root.remove(FilesSection)

    Tree.write(str(OutputPath), encoding='unicode', xml_declaration=True)
    print(f"\n[+] Saved decodified CT to: {OutputPath}")
    return DecodedFiles


def encode_file_to_base85(Data):
    Compressed = zlib.compress(Data, 9)[2:-4]
    return ce_base85_encode(Compressed)


def encode_lua_to_ct(LuaPath, CtPath, LuaFilename=None):
    LuaPath = Path(LuaPath)
    CtPath = Path(CtPath)
    if not LuaFilename:
        LuaFilename = LuaPath.name

    if not LuaPath.exists():
        print(f"[!] Lua file not found: {LuaPath}")
        return

    if not CtPath.exists():
        print(f"[!] CT file not found: {CtPath}")
        return

    LuaData = LuaPath.read_bytes()
    Encoded = encode_file_to_base85(LuaData)
    print(f"[*] Encoded {LuaFilename}: {len(LuaData)} -> {len(Encoded)} chars")

    Tree = ET.parse(CtPath)
    Root = Tree.getroot()

    FilesSection = Root.find('Files')
    if FilesSection is None:
        FilesSection = ET.SubElement(Root, 'Files')

    ExistingFiles = [Fe.find('Filename') for Fe in FilesSection.findall('File')
                     if Fe.find('Filename') is not None and Fe.find('Filename').text == LuaFilename]
    if ExistingFiles:
        print(f"[!] File '{LuaFilename}' already exists in CT, skipping. Remove it first.")
        return

    FileElem = ET.SubElement(FilesSection, 'File')
    ET.SubElement(FileElem, 'Filename').text = LuaFilename
    ET.SubElement(FileElem, 'FileEncoding').text = "Ascii85"
    ET.SubElement(FileElem, 'Content').text = Encoded

    Tree.write(str(CtPath), encoding='unicode', xml_declaration=True)
    print(f"[+] Added {LuaFilename} to {CtPath}")


def raw_decode(CtPath):
    CtPath = Path(CtPath)
    if not CtPath.exists():
        print(f"[!] File not found: {CtPath}")
        return

    Tree = ET.parse(CtPath)
    Root = Tree.getroot()
    FilesSection = Root.find('Files')
    if FilesSection is None:
        print("[!] No <Files> section")
        return

    for Fe in FilesSection.findall('File'):
        FNameElem = Fe.find('Filename')
        ContentElem = Fe.find('Content')
        EncElem = Fe.find('FileEncoding')
        if FNameElem is None or ContentElem is None or EncElem is None:
            continue
        Filename = FNameElem.text
        Encoded = ContentElem.text
        Encoding = EncElem.text
        print(f"\n=== {Filename} ({Encoding}) ===")
        try:
            Raw = ce_base85_decode(Encoded)
        except ValueError as e:
            print(f"    [!] Decode error: {e}")
            continue
        try:
            Decompressed = zlib.decompress(Raw, -15)
        except zlib.error:
            Decompressed = Raw
        OutPath = CtPath.parent / Filename
        OutPath.write_bytes(Decompressed)
        print(f"Saved to: {OutPath} ({len(Decompressed)} bytes)")


def main():
    if len(sys.argv) < 2:
        print("Usage:")
        print(f"  {sys.argv[0]} decode <input.ct> [output.ct]     - Decode Base85 files and inline into CT")
        print(f"  {sys.argv[0]} encode <lua_file> <ct_file>      - Encode Lua file and add to CT")
        print(f"  {sys.argv[0]} raw <input.ct>                    - Decode and dump raw file contents")
        return

    Cmd = sys.argv[1].lower()

    if Cmd == 'decode':
        if len(sys.argv) < 3:
            print("[!] Need input CT path")
            return
        Output = sys.argv[3] if len(sys.argv) > 3 else None
        decode_ct_file(sys.argv[2], Output)

    elif Cmd == 'encode':
        if len(sys.argv) < 4:
            print("[!] Need lua_file and ct_file")
            return
        LuaName = sys.argv[4] if len(sys.argv) > 4 else None
        encode_lua_to_ct(sys.argv[2], sys.argv[3], LuaName)

    elif Cmd == 'raw':
        if len(sys.argv) < 3:
            print("[!] Need input CT path")
            return
        raw_decode(sys.argv[2])

    else:
        print(f"[!] Unknown command: {Cmd}")


if __name__ == '__main__':
    main()
