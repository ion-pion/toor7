n=$1; src=$2; shift 2; mkdir -p t
ffmpeg -v error -y -f lavfi -i "$src" -c:a aac "$@" t/$n.m4a && python3 dem.py t/$n.m4a t/$n.apk a && ffmpeg -v error -y -flags2 +skip_manual -i t/$n.m4a -f f32le t/$n.f32 && echo "== $n $(./ha t/$n.apk t/$n.f32)"
