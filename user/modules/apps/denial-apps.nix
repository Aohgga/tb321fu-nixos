# The four phone-style Denial apps. Settings and the Polkit agent are already
# part of user/pkgs/denial; these additional packages expect Phonewave services
# (dmail, braun, steinerd) for their data. They are installed regardless, but
# will report their service as unavailable until Phonewave is brought up.
{ pkgs, ... }:

{
  environment.systemPackages = [
    (import ../../pkgs/denial-apps { inherit pkgs; })
  ];
}
