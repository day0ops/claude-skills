# Lists remote elements that overwriting with the local file would lose or revert:
# those missing locally, or with a higher version than the local copy.
# Matches on id, then seed, because the API replaces non-standard ids on upload.
# Usage: jq -r --slurpfile local in.excalidraw -f remote-changes.jq remote.json

($local[0].elements) as $l
| ($l | map({(.id): .version}) | add // {}) as $byId
| ($l | map(select(.seed != null) | {(.seed | tostring): .version}) | add // {}) as $bySeed
| .elements[]
| select(.isDeleted | not)
| ($byId[.id] // $bySeed[.seed | tostring]) as $localVersion
| select($localVersion == null or .version > $localVersion)
| [(if $localVersion == null then "added" else "edited" end), .type, .id, (.text // "")]
| @tsv
