# Toor7 A1: the window Pixipogo needs (GL, sound, files, the host's apps), put in Byz7's tools as ecran.dex
for f in ecran-cubn33.dex ecran-cubn18.dex; do
  if [ -f /sdcard/Download/$f ]; then
    cp -f /sdcard/Download/$f $EULA_UNELTE/ecran.dex && echo "   window: $f" && exit 0
  fi
done
echo "   no ecran-cubn33.dex (or cubn18) in Download: the window stays as it is"
