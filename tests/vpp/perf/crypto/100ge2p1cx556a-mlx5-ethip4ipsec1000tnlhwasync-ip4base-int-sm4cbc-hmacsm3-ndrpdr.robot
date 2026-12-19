# Copyright (c) 2026 Montage Technology and/or its affiliates.
# Licensed under the Apache License, Version 2.0 (the "License");

*** Settings ***
| Resource | resources/libraries/robot/shared/default.robot
|
| Force Tags | 3_NODE_SINGLE_LINK_TOPO | PERFTEST | HW_ENV | SCALE | NDRPDR
| ... | IP4FWD | IPSEC | IPSECHW | ASYNC | IPSECINT | NIC_Mellanox-CX556A
| ... | TNL_1000 | SM4_128_CBC | HMAC_SM3_128 | GM | HW_TSSE
| ... | RXQ_SIZE_0 | TXQ_SIZE_0 | DRV_MLX5_CORE
| ... | mlx5-ethip4ipsec1000tnlhwasync-ip4base-int-sm4cbc-hmacsm3
|
| Suite Setup | Setup suite topology interfaces | performance | cryptohw
| Suite Teardown | Tear down suite | performance
| Test Setup | Setup test | performance
| Test Teardown | Tear down test | crypto | ipsec | performance
|
| Test Template | Local Template
|
| Documentation | **GM/T 0022 & 0023-2023: IPv4 IPsec 1000-tunnel SM4-128-CBC + HMAC-SM3-128 (M88STAR5 HW async).**

*** Variables ***
| @{plugins_to_enable}= | dpdk_plugin.so | perfmon_plugin.so
| ... | crypto_native_plugin.so
| ... | crypto_ipsecmb_plugin.so | crypto_openssl_plugin.so | ipip_plugin.so
| ${crypto_type}= | HW_TSSE
| ${encr_alg}= | SM4 CBC 128
| ${auth_alg}= | SM3 128
| ${nic_name}= | Mellanox-CX556A
| ${nic_driver}= | mlx5_core
| ${nic_rxq_size}= | 0
| ${nic_txq_size}= | 0
| ${nic_pfs}= | 2
| ${nic_vfs}= | 0
| ${osi_layer}= | L3
| ${overhead}= | ${78}
| ${tg_if1_ip4}= | 192.168.10.254
| ${dut1_if1_ip4}= | 192.168.10.11
| ${dut1_if2_ip4}= | 100.0.0.1
| ${dut2_if1_ip4}= | 200.0.0.102
| ${dut2_if2_ip4}= | 192.168.20.11
| ${tg_if2_ip4}= | 192.168.20.254
| ${raddr_ip4}= | 20.0.0.0
| ${laddr_ip4}= | 10.0.0.0
| ${addr_range}= | ${24}
| ${n_tunnels}= | ${1000}
| ${rxq_ratio}= | ${2}
| ${traffic_profile}= | trex-stl-ethip4-ip4dst${n_tunnels}

*** Keywords ***
| Local Template
| | [Arguments] | ${frame_size} | ${phy_cores} | ${rxq}=${None}
| | Set Test Variable | \${frame_size}
| | Set Max Rate And Jumbo
| | Add worker threads to all DUTs | ${phy_cores} | ${rxq}
| | Pre-initialize layer driver | ${nic_driver}
| | Apply startup configuration on all VPP DUTs
| | Initialize layer driver | ${nic_driver}
| | Initialize layer interface
| | Enable IPSec Async Mode on all VPP DUTs
| | Initialize IPSec in 3-node circular topology
| | VPP IPsec Create Tunnel Interfaces
| | ... | ${nodes} | ${dut1_if2_ip4} | ${dut2_if1_ip4} | ${DUT1_${int}2}[0]
| | ... | ${DUT2_${int}1}[0] | ${n_tunnels} | ${encr_alg} | ${auth_alg}
| | ... | ${laddr_ip4} | ${raddr_ip4} | ${addr_range}
| | Find NDR and PDR intervals using optimized search

*** Test Cases ***
| 64B-4c-mlx5-ethip4ipsec1000tnlhwasync-ip4base-int-sm4cbc-hmacsm3-ndrpdr
| | [Tags] | 64B | 4C | GMT0023
| | frame_size=${64} | phy_cores=${4}

| 1428B-4c-mlx5-ethip4ipsec1000tnlhwasync-ip4base-int-sm4cbc-hmacsm3-ndrpdr
| | [Tags] | 1428B | 4C | GMT0023
| | frame_size=${1428} | phy_cores=${4}
