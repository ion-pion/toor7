# gen.sh name size seconds source x264-options...
n=$1; s=$2; t=$3; src=$4; shift 4
mkdir -p t; case $src in
 test) in="testsrc2=s=$s:r=25:d=$t";; mand) in="mandelbrot=s=$s:r=25,trim=duration=$t";; life) in="life=s=$s:r=25:mold=10:ratio=0.1,format=yuv420p,trim=duration=$t";;
 mix) in="testsrc2=s=$s:r=25:d=$t[a];mandelbrot=s=$s:r=25,trim=duration=$t[b];[a][b]blend=all_expr='A*(1-min(T/$t,1))+B*min(T/$t,1)',noise=alls=8:allf=t";; esac
ffmpeg -v error -y -f lavfi -i "$in" -c:v libx264 -pix_fmt yuv420p "$@" t/$n.mp4 && python3 dem.py t/$n.mp4 t/$n.pak && ffmpeg -v error -y -i t/$n.mp4 -fps_mode passthrough -f rawvideo t/$n.yuv && echo "== $n: $(./h t/$n.pak t/$n.yuv | tail -1)"
