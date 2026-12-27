# The bar as set up on the x1: nothing in the middle, the clock at the far
# right, no tray and no dock button. Widgets this does not name stay put.
def without($ids): map(select(.id as $i | $ids | index($i) | not));
def has($id): any(.[]; .id == $id);

([.bar.layout[][] | select(.id == "omarchy.clock")][0] // {id: "omarchy.clock"}) as $clock
| .bar.layout |= (
    map_values(without(["omarchy.clock"]))
    | .left |= map(if .id == "omarchy.workspaces" then .id = $ws else . end)
    | .center //= []
    | .centerEnd = ((.centerEnd // []) | without(["omarchy.elsewhen", "omarchy.weather", "omaplug", "omarchy.menu", "omarchy.system-update"]))
    | .tray = []
    | .right |= without(["omarchy.tray", $dock])
    | (if $hascat and ([.[][]] | has($cat) | not) then
        (.right | map(.id) | index("omarchy.keyboard-layout")) as $k
        | .right |= (.[:($k // -1) + 1] + [{id: $cat, runner: "runcat"}] + .[($k // -1) + 1:])
      else . end)
    | (if $hascc and ([.[][]] | has($cc) | not) then .right += [{id: $cc}] else . end)
    | .right += [$clock]
  )
# Without its bar button the dock only loads if it is listed here.
| .plugins = ((.plugins // []) | if has($dock) then . else . + [{id: $dock}] end)
| .disabledPlugins = ((.disabledPlugins // []) | if index("omarchy.dock") then . else . + ["omarchy.dock"] end)
