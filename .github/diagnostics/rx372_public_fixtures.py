#!/usr/bin/env python3
"""Public diagnostic only. No new private asset bytes are used or asserted."""
from pathlib import Path
import json, shutil, subprocess, struct, zlib
root=Path("game").resolve()
art=root/"assets/art"
old=art/"rx3"
copies={}
def copy(src,dst):
    assert src.is_file() and not dst.exists(), (src,dst)
    dst.parent.mkdir(parents=True,exist_ok=True)
    shutil.copyfile(src,dst)
    copies[str(dst.relative_to(root))]=str(src.relative_to(root))
copy(old/"intro_port.png",old/"intro_ledger.png")
copy(old/"items/abstract_module_b.png",old/"items/f3_module_b.png")
copy(old/"items/fictional_gear.png",old/"items/f3_receiver_v1.png")
for material in ("metal","plastic","paper","fabric","glass"):
    for suffix in ("base","wear_1","wear_2","wear_3","wear_4"):
        name=f"{material}_{suffix}.png"
        copy(old/"surfaces"/name,art/"rx32_surfaces"/name)
for dst,src in {"book":"guide","gauge":"phone","loupe":"lens","tester":"phone","work_mat":"stock_cell"}.items():
    copy(old/(src+".png"),art/"rx34_counter"/(dst+".png"))
copy(old/"shop_counter.png",art/"rx35/counter.png")
copy(old/"work_room.png",art/"rx35/workroom.png")
def chunk(t,d):
    return struct.pack(">I",len(d))+t+d+struct.pack(">I",zlib.crc32(t+d)&0xffffffff)
mask=art/"rx35/window_masks.png"
assert not mask.exists()
mask.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",640,720,8,6,0,0,0))+chunk(b"IDAT",zlib.compress((b"\x00"+b"\x00"*(640*4))*720))+chunk(b"IEND",b""))
copies[str(mask.relative_to(root))]="synthetic transparent diagnostic mask"
# Run the already public pinned font preparation from the parent checkout;
# its old public soundtrack verification remains unchanged.
previous=subprocess.check_output(["git","show","823e5e6801d0efdeddddf8eaae449824e6953c44:game/tools/prepare_runtime_assets.py"],text=True)
exec(compile(previous,"public-parent-runtime-prep","exec"),{"__file__":str(root/"tools/prepare_runtime_assets.py"),"__name__":"__main__"})
audio=root/"assets/audio/Exit_Not_Included_Main_Theme.ogg"
assert not audio.exists()
subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-f","lavfi","-i","anullsrc=r=44100:cl=stereo","-t","124.4","-c:a","libvorbis",str(audio)],check=True)
copies[str(audio.relative_to(root))]="synthetic silence; not original soundtrack"
Path("evidence").mkdir(exist_ok=True)
Path("evidence/fixture-scope.json").write_text(json.dumps({"classification":"PUBLIC_SOURCE_FIXTURE_DIAGNOSTIC_ONLY","copies":copies,"blocked":["original current artwork bytes and registry","original soundtrack bytes/hash and audible acceptance","original product visual acceptance","unmodified full fixed certification (original soundtrack required)"],"note":"The game sources and test assertions are not edited. Existing public art and synthetic silence are diagnostic inputs, not product assets."},indent=2))
subprocess.run(["git","diff","--exit-code","--","game/src","game/tests","game/data","game/tools"],check=True)
print("PUBLIC_FIXTURE_READY; ORIGINAL_ART_AUDIO_VALIDATION_BLOCKED")
