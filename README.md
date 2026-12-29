# vshmaps

FastDL content for a TF2 VSH server, served by GitHub Pages.

## Server config (`tf/cfg/server.cfg`)

```
sv_downloadurl "https://senni2127u.github.io/vshmaps/"
sv_allowdownload 1
sv_allowupload 0
```

## Adding or updating content

Run on the game server, from a clone of this repo:

```bash
./update.sh /path/to/tf                        # no maps, other content only
./update.sh /path/to/tf 'vsh_mymap' 'arena_*'  # plus these maps
```

Only list custom maps: players already have the ones that ship with TF2.

The script copies those maps, plus loose materials, models, sounds and
particles, from `tf/` and `tf/custom/*/`. It compresses them to `.bz2`,
commits and pushes. It never changes the server's own files, and it does not
read VPKs or remove old files from this repo.

If your login can't read the `tf` folder (normal with AMP), the script asks for
your sudo password and reads the files that way. Don't run it with `sudo`.

Set `NO_PUSH=1` to commit without pushing.
