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
./update.sh /path/to/tf              # maps named vsh_*
./update.sh /path/to/tf 'vsh_*' 'arena_*'   # choose the map names
```

The script copies those maps, plus loose materials, models, sounds and
particles, from `tf/` and `tf/custom/*/`. It compresses them to `.bz2`,
commits and pushes. It never changes the server's own files, and it does not
read VPKs or remove old files from this repo.

Set `NO_PUSH=1` to commit without pushing.
