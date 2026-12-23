# Converts legacy arrow bindings ({focus, gap}) to the {fixedPoint, mode} form the
# Excalidraw+ API requires. Bindings already in the new form are left untouched.
# Usage: jq -f upgrade-bindings.jq in.excalidraw > out.excalidraw

def clamp: if . < 0 then 0 elif . > 1 then 1 else . end;

# fixedPoint is the arrow endpoint as a 0..1 ratio of the bound shape's box.
def upgrade($shapes; $arrow; $point):
  if . == null or .fixedPoint != null then .
  else $shapes[.elementId] as $s
    | if $s == null then null
      else {
        elementId,
        mode: "orbit",
        fixedPoint: [
          (($arrow.x + $point[0] - $s.x) / ([$s.width, 1] | max) | clamp),
          (($arrow.y + $point[1] - $s.y) / ([$s.height, 1] | max) | clamp)
        ]
      }
      end
  end;

(.elements | map({(.id): .}) | add // {}) as $shapes
| .elements |= map(
    if .type == "arrow" then
      . as $a
      | .startBinding |= upgrade($shapes; $a; $a.points[0])
      | .endBinding |= upgrade($shapes; $a; $a.points[-1])
    else . end)
