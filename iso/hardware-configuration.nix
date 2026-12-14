# The live ISO has no fixed hardware: the CD module supplies the root filesystem,
# and these modules cover most machines' storage before the real config is generated.
{ lib, ... }:
{
	boot.initrd.availableKernelModules = [
		"xhci_pci" "ahci" "nvme" "usb_storage" "sd_mod"
		"rtsx_pci_sdmmc" "virtio_pci" "virtio_blk"
	];
	boot.kernelModules = [ "kvm-intel" "kvm-amd" ];

	nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}