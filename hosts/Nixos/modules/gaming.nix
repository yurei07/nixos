# CPU boost while gaming and the performance overlay.
{ pkgs, ... }:
{
	programs.gamemode.enable = true;
	environment.systemPackages = [ pkgs.mangohud ];
}
