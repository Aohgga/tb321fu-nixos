# The TB321FU panel is exposed as DSI-1.  Keep the preferred mode, but scale
# the 1600x2560 panel by 2.0 and use scrolling workspaces.
{ ... }:
{
  programs.umbriel.settings = {
    output = {
      "DSI-1" = {
        enabled = true;
        focus_at_startup = true;
        position = [ 0 0 ];
        scale = 2.0;
        transform = "normal";
        workspaces = "dynamic";
        min_workspaces = 1;
        workspace_axis = "vertical";
        layout.mode = "scrolling";
      };
    };
  };
}
