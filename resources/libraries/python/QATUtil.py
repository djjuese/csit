# Copyright (c) 2025 Cisco and/or its affiliates.
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at:
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

"""QAT util library."""

from resources.libraries.python.DUTSetup import DUTSetup
from resources.libraries.python.topology import NodeType, Topology
from resources.libraries.python.VPPUtil import VPPUtil
from resources.libraries.python.ssh import exec_cmd_no_error


class QATUtil:
    """Contains methods for setting up QATs."""

    @staticmethod
    def crypto_device_verify_on_all_duts(nodes):
        """Verify if Crypto QAT device and its virtual functions are initialized
        on all DUTs.

        :param nodes: Nodes in the topology.
        :type nodes: dict
        """
        VPPUtil.stop_vpp_service_on_all_duts(nodes)

        for node in nodes.values():
            if node["type"] == NodeType.DUT:
                cryptodevs = Topology.get_cryptodev(node)
                if not cryptodevs:
                    return
                for device in cryptodevs.values():
                    QATUtil.crypto_device_init(node, device)

    @staticmethod
    def crypto_device_init(node, device):
        """Init Crypto HW device (Intel QAT or Montage M88STAR5 TSSE) VFs on DUT.

        :param node: DUT node.
        :device: Crypto device entry from topology file.
        :type node: dict
        :type device: dict
        """
        if device.get("driver") == "tsse":
            # Montage M88STAR5 PCIe crypto card: VFs are bound to vfio-pci
            # without Intel adf_ctl management.
            DUTSetup.verify_kernel_module(node, "vfio-pci", force_load=True)
            numvfs = int(device.get("numvfs", 0))
            if numvfs > 0:
                pf_pci = device["pci_address"]
                cmd = (
                    f"bash -c 'for i in $(seq 0 {numvfs - 1}); do "
                    f"vf=$(readlink -f /sys/bus/pci/devices/{pf_pci}/virtfn$i); "
                    f"bdf=$(basename \"$vf\"); "
                    f"cur=$(basename $(readlink -f \"$vf/driver\" 2>/dev/null) 2>/dev/null || true); "
                    f"if [ \"$cur\" != \"vfio-pci\" ]; then "
                    f"  [ -n \"$cur\" ] && echo \"$bdf\" > \"$vf/driver/unbind\" || true; "
                    f"  echo vfio-pci > \"$vf/driver_override\"; "
                    f"  echo \"$bdf\" > /sys/bus/pci/drivers/vfio-pci/bind; "
                    f"fi; done'"
                )
                exec_cmd_no_error(
                    node,
                    cmd,
                    sudo=True,
                    message="Failed to verify/bind M88STAR5 TSSE VFs to vfio-pci!",
                )
            return

        DUTSetup.verify_kernel_module(node, device["module"], force_load=True)

        exec_cmd_no_error(
            node, f"adf_ctl {device['qat_dev']} restart",
            sudo=True, message="Failed to reset crypto device!"
        )

        exec_cmd_no_error(
            node, f"adf_ctl {device['qat_dev']} status",
            sudo=True, retries=10, message="Failed to status crypto device!"
        )

        # Initialize QAT VFs.
        if int(device["numvfs"]) > 0:
            path = f"drivers/{device['driver']}"
            DUTSetup.set_sriov_numvfs(
                node, device["pci_address"], path=path,
                numvfs=device["numvfs"]
            )

        if device["driver"] not in ["c4xxx"]:
            for cvf in range(int(device["numvfs"])):
                DUTSetup.pci_vf_driver_unbind(
                    node, device["pci_address"], cvf
                )
                DUTSetup.pci_vf_driver_bind(
                    node, device["pci_address"], cvf, "vfio-pci"
                )