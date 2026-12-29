extends SceneTree
## Checks for game 5, The Tower: the rules step by step, then the real screen
## with key presses, saving, and its box on the start menu.
## Run from the repository root with:
##   godot --headless --path game --fixed-fps 60 -s res://tests/tower_tests.gd
## Prints PASS/FAIL lines and exits with code 1 on any failure.

const FRAME := 1.0 / 60.0

var failures := 0


const RANGE_PRICES := "50 78 114 160 217 285 366 461 569 691 828 980 1.15K 1.33K 1.53K 1.74K 1.98K 2.23K 2.49K 2.78K 3.08K 3.40K 3.74K 4.09K 4.47K 4.86K 5.27K 5.71K 6.16K 6.63K 7.12K 7.63K 8.16K 8.71K 9.29K 9.88K 10.49K 11.13K 11.78K 12.46K 13.16K 13.88K 14.62K 15.38K 16.17K 16.98K 17.81K 18.66K 19.53K 20.43K 21.99K 22.96K 23.95K 24.97K 26.01K 27.08K 28.17K 29.28K 30.42K 31.59K 32.78K 33.99K 35.22K 36.49K 37.77K 39.09K 40.42K 41.79K 43.17K 44.59K 46.03K 47.49K 48.98K 50.50K 52.04K 56.29K 57.96K 59.67K 61.40K"
const RAPID_PRICES := "120 183 257 343 444 560 693 845 1.01K 1.20K 1.41K 1.65K 1.90K 2.17K 2.47K 2.79K 3.14K 3.51K 3.90K 4.32K 4.76K 5.23K 5.73K 6.25K 6.81K 7.38K 7.99K 8.63K 9.29K 9.98K 10.70K 11.45K 12.24K 13.05K 13.89K 14.76K 15.66K 16.60K 17.56K 18.56K 19.59K 20.65K 21.75K 22.87K 24.03K 25.23K 26.46K 27.72K 29.01K 30.34K 32.65K 34.09K 35.57K 37.08K 38.63K 40.21K 41.83K 43.49K 45.19K 46.92K 48.69K 50.50K 52.34K 54.23K 56.15K 58.11K 60.11K 62.15K 64.22K 66.34K 68.50K 70.69K 72.93K 75.20K 77.52K 83.86K 86.38K 88.94K 91.54K 94.18K 96.87K 99.60K 102.37K 105.19K 108.05K 110.95K 113.90K 116.90K 119.93K 123.02K 126.14K 129.31K 132.53K 135.79K 139.10K 142.45K 145.85K 149.30K 152.79K"
const BOUNCE_PRICES := "200 279 368 472 591 728 884 1.06K 1.26K 1.48K 1.72K 1.99K 2.28K 2.59K 2.94K 3.31K 3.70K 4.13K 4.58K 5.06K 5.57K 6.11K 6.68K 7.29K 7.92K 8.58K 9.28K 10.01K 10.78K 11.57K 12.40K 13.27K 14.17K 15.10K 16.07K 17.08K 18.12K 19.20K 20.32K 21.47K 22.66K 23.89K 25.15K 26.45K 27.80K 29.18K 30.60K 32.06K 33.56K 35.10K 37.78K 39.45K 41.16K 42.91K 44.71K 46.55K 48.43K 50.35K 52.32K 54.33K 56.39K 58.49K 60.64K 62.83K 65.07K 67.35K 69.67K 72.05K 74.46K 76.93K 79.44K 82.00K 84.60K 87.26K 89.96K 97.34K 100.27K 103.26K 106.29K 109.38K 112.52K 115.70K 118.94K 122.24K 125.58K"
const BOUNCE_RANGE_PRICES := "200 279 368 472 591 728 884 1.06K 1.26K 1.48K 1.72K 1.99K 2.28K 2.59K 2.94K 3.31K 3.70K 4.13K 4.58K 5.06K 5.57K 6.11K 6.68K 7.29K 7.92K 8.58K 9.28K 10.01K 10.78K 11.57K 12.40K 13.27K 14.17K 15.10K 16.07K 17.08K 18.12K 19.20K 20.32K 21.47K 226.58K 238.86K 251.51K 2.65M 2.78M 2.92M 33.66M 35.26M 36.91M 424.67M 457.10M 477.30M 5.98B 6.23B 77.90B 81.10B 84.38B 1.14T 1.19T 1.23T"
const SUPER_CHANCE_PRICES := "50.00K 125.01K 200.23K 277.07K 359.81K 457.72K 587.58K 776.32K 1.06M 1.51M 2.18M 3.19M 4.65M 6.72M 9.60M 13.51M 18.73M 25.58M 34.42M 45.70M 59.88M 77.54M 99.30M 125.85M 157.99M 196.57M 242.56M 297.01M 361.09M 436.05M 523.28M 624.27M 740.65M 874.17M 1.03B 1.20B 1.40B 1.62B 1.87B 2.15B 2.47B 2.82B 3.21B 3.64B 4.12B 4.66B 5.24B 5.89B 6.60B 7.37B 8.47B 9.42B 10.47B 11.60B 12.83B 14.17B 15.61B 17.18B 18.87B 20.70B 22.66B 24.78B 27.05B 29.49B 32.11B 34.91B 37.91B 41.12B 44.55B 48.20B 52.09B 56.24B 60.65B 65.34B 70.32B 79.39B 85.27B 91.51B 98.11B 105.10B 112.49B 120.29B 128.53B 137.22B 146.39B 156.05B 166.23B 176.93B 188.20B 200.04B 212.48B 225.54B 239.25B 253.64B 268.72B 284.52B 301.07B 318.40B 336.53B 355.49B"
# Super critical factor: level, price, coins in total.
const SUPER_FACTOR_TABLE := "1 30.00K 0; 10 847.80K 3.29e6; 20 17.60M 70.55e6; 30 145.09M 779.32e6; 40 652.71M 4.53e9; 50 2.09B 17.87e9; 60 5.54B 55.9e9; 70 12.30B 144.96e9; 80 25.76B 335.12e9; 90 89.88B 892.71e9; 100 618.84B 4.75e12; 110 4.37T 32.46e12; 120 28.70T 214.5e12"
# Super critical research: minutes, then coins, which both share.
const SUPER_CHANCE_MINUTES := [1666, 2501, 3354, 4284, 5394, 6839, 8830, 11633, 15576, 21045, 28490, 38426, 51432, 68155, 89310, 115681, 148122, 187557, 234985, 291475, 358171, 436292, 527132, 632061, 752525, 890050, 1046236, 1222766, 1421401, 1643980, 1892426, 2168741, 2475009, 2813396, 3186152, 3595609, 4044184, 4534378, 5068774, 5650046, 6280949, 6964324, 7703102, 8500298, 9359016, 10282446, 11273868, 12336652, 13474252, 14690218]
const SUPER_FACTOR_MINUTES := [1666, 2501, 3351, 4261, 5298, 6562, 8178, 10301, 13111, 16821, 21666, 27914, 35858, 45821, 58151, 73229, 91458, 113274, 139138, 169541, 204999, 246061, 293298, 347314, 408738, 478229, 556471, 644181, 742098, 850994, 971666, 1104941, 1251671, 1412741, 1589058, 1781562, 1991218, 2219021, 2465991, 2733181]
const SUPER_COINS := [200000, 401000, 625990, 974770, 1680000, 3130000, 5940000, 10970000, 19360000, 32540000, 52320000, 80840000, 120670000, 174800000, 246670000, 340200000, 459820000, 610490000, 797730000, 1030000000, 1310000000, 1640000000, 2040000000, 2520000000, 3070000000, 3720000000, 4480000000, 5340000000, 6340000000, 7480000000, 8770000000, 10230000000, 11870000000, 13720000000, 15780000000, 18080000000, 20640000000, 23480000000, 26610000000, 30070000000, 33870000000, 38030000000, 42600000000, 47580000000, 53000000000, 58910000000, 65320000000, 72260000000, 79780000000, 87900000000]
# Health: level, value, price, coins in total. Rend armour: level, price, total.
const HEALTH_TABLE := "1 10 30 0; 100 21.56K 77.22K 2.40M; 200 143.01K 610.35K 31.28M; 300 431.24K 1.50M 133.83M; 400 943.90K 2.86M 348.62M; 500 1.73M 4.70M 723.02M; 600 2.85M 7.05M 1.31B; 700 4.33M 9.94M 2.15B; 800 6.23M 13.39M 3.32B; 900 8.59M 17.41M 4.86B; 1000 11.44M 22.03M 6.82B; 1100 14.83M 27.24M 9.29B; 1200 18.79M 33.08M 12.30B; 1300 23.36M 39.54M 15.93B; 1400 28.58M 46.64M 20.24B; 1500 34.48M 54.40M 25.29B; 1600 41.10M 62.82M 31.15B; 1700 48.48M 71.92M 37.88B; 1800 56.63M 81.70M 45.56B; 1900 65.61M 92.17M 54.25B; 2000 75.44M 103.33M 64.03B; 2100 86.15M 115.21M 74.96B; 2200 97.78M 127.81M 87.11B; 2300 110.35M 141.13M 100.56B; 2400 123.89M 155.18M 115.37B; 2500 138.45M 169.97M 131.63B; 2600 154.04M 185.50M 149.40B; 2700 170.70M 201.79M 168.77B; 2800 188.46M 218.84M 189.81B; 2900 207.34M 236.66M 212.58B; 3000 227.37M 255.24M 237.18B; 3100 248.59M 274.61M 263.68B; 3200 271.01M 294.75M 292.15B; 3300 294.68M 315.69M 322.67B; 3400 319.61M 337.42M 355.33B; 3500 345.84M 359.96M 390.21B; 3600 373.39M 383.30M 427.37B; 3700 402.29M 407.45M 466.92B; 3800 432.56M 432.42M 508.92B; 3900 464.24M 458.20M 553.45B; 4000 497.34M 484.82M 600.61B; 4100 531.90M 512.27M 650.47B; 4200 567.94M 540.55M 703.12B; 4300 605.49M 569.67M 758.64B; 4400 644.56M 599.64M 817.11B; 4500 685.20M 630.46M 878.63B; 4600 727.42M 662.13M 943.26B; 4700 771.25M 694.66M 1.01T; 4800 816.72M 728.06M 1.08T; 4900 863.84M 762.32M 1.16T; 5000 912.65M 797.45M 1.23T; 5100 1.12B 1.67B 1.40T; 5200 1.37B 3.48B 1.74T; 5300 1.68B 7.26B 2.45T; 5400 2.05B 15.15B 3.93T; 5500 2.50B 39.45B 7.80T; 5600 3.05B 102.67B 17.87T; 5700 3.72B 267.02B 44.06T; 5800 4.53B 693.95B 112.14T; 5900 5.52B 1.80T 289.02T; 6000 6.71B 4.68T 748.26T"
const REGEN_TABLE := "100 269 77.22K 2.40M; 200 1.41K 610.35K 31.28M; 300 3.87K 1.50M 133.83M; 400 9.02K 2.86M 348.62M; 500 17.68K 4.70M 723.02M; 600 40.56K 7.05M 1.31B; 700 120.37K 9.94M 2.15B; 800 300.09K 13.39M 3.32B; 900 619.26K 17.41M 4.86B; 1000 1.12M 22.03M 6.82B; 1100 1.82M 27.24M 9.29B; 1200 2.78M 33.08M 12.30B; 1300 4.02M 39.54M 15.93B; 1400 5.58M 46.64M 20.24B; 1500 7.48M 54.40M 25.29B; 1600 9.76M 62.82M 31.15B; 1700 12.46M 71.92M 37.88B; 1800 15.59M 81.70M 45.56B; 1900 19.21M 92.17M 54.25B; 2000 23.32M 103.33M 64.03B; 2100 27.98M 115.21M 74.96B; 2200 33.19M 127.81M 87.11B; 2300 39.01M 141.13M 100.56B; 2400 45.44M 155.18M 115.37B; 2500 52.53M 169.97M 131.63B; 2600 60.30M 185.50M 149.40B; 2700 68.78M 201.79M 168.77B; 2800 78.00M 218.84M 189.81B; 2900 87.98M 236.66M 212.58B; 3000 98.77M 255.24M 237.18B; 3100 110.37M 274.61M 263.68B; 3200 122.82M 294.75M 292.15B; 3300 136.16M 315.69M 322.67B; 3400 150.40M 337.42M 355.33B; 3500 165.57M 359.96M 390.21B; 3600 181.70M 383.30M 427.37B; 3700 198.82M 407.45M 466.92B; 3800 216.95M 432.42M 508.92B; 3900 236.12M 458.20M 553.45B; 4000 256.36M 484.82M 600.61B; 4100 277.70M 512.27M 650.47B; 4200 300.15M 540.55M 703.12B; 4300 323.75M 569.67M 758.64B; 4400 348.53M 599.64M 817.11B; 4500 374.50M 630.46M 878.63B; 4600 401.69M 662.13M 943.26B; 4700 430.14M 694.66M 1.01T; 4800 459.86M 728.06M 1.08T; 4900 490.88M 762.32M 1.16T; 5000 523.23M 797.45M 1.23T; 5100 707.80M 1.25B 1.36T; 5200 956.20M 1.96B 1.55T; 5300 1.29B 3.06B 1.85T; 5400 1.74B 4.79B 2.32T; 5500 2.34B 9.99B 3.30T; 5600 3.15B 20.79B 5.34T; 5700 4.22B 43.26B 9.58T; 5800 5.67B 89.94B 18.40T; 5900 7.60B 186.86B 36.74T; 6000 10.17B 388.00B 74.83T"
const DEFENCE_PRICES := "50 76 109 151 203 266 340 426 525 636 760 898 1.05K 1.22K 1.40K 1.59K 1.80K 2.03K 2.27K 2.52K 2.79K 3.08K 3.39K 3.71K 4.04K 4.40K 4.77K 5.16K 5.56K 5.99K 6.43K 6.89K 7.36K 7.86K 8.37K 8.90K 9.45K 10.02K 10.60K 11.21K 11.83K 12.48K 13.14K 13.82K 14.53K 15.25K 15.99K 16.75K 17.53K 18.33K 19.72K 20.59K 21.48K 22.38K 23.31K 24.26K 25.24K 26.23K 27.24K 28.28K 29.34K 30.42K 31.52K 32.64K 33.79K 34.95K 36.14K 37.36K 38.59K 39.85K 41.13K 42.43K 43.75K 45.10K 46.47K 50.26K 51.74K 53.26K 54.79K 56.35K 57.93K 59.54K 61.18K 62.84K 64.52K 66.23K 67.96K 69.72K 71.50K 73.31K 75.14K 77.00K 78.89K 80.80K 82.73K 84.69K 86.68K 88.69K 90.73K"
const DEFENCE_RESEARCH := "0 0 59 5000; 0 1 51 7500; 0 2 51 24000; 0 4 13 90500; 0 6 13 267000; 0 9 6 637500; 0 13 11 1310000; 0 18 47 2420000; 1 2 14 4110000; 1 11 54 6580000; 2 0 7 10020000; 2 15 18 14660000; 3 9 48 20760000; 4 8 2 28590000; 5 10 25 38440000; 6 17 22 50650000; 8 5 18 65570000; 9 22 39 83550000; 11 21 53 105010000; 14 3 26 130350000; 16 15 46 160040000; 19 11 22 194520000; 22 14 40 234290000; 26 2 12 279880000; 29 22 25 331820000; 34 3 49 390670000; 38 18 55 457020000; 43 20 13 531490000; 49 8 13 614700000; 55 7 27 707330000; 61 18 27 810050000; 68 17 43 923570000; 76 5 48 1050000000; 84 7 15 1190000000; 92 22 36 1340000000; 102 4 25 1500000000; 112 1 14 1680000000; 122 13 37 1870000000; 133 18 8 2090000000; 145 15 21 2310000000; 158 5 50 2560000000; 171 14 11 2830000000; 185 16 58 3110000000; 200 14 46 3420000000; 216 8 11 3750000000; 232 21 49 4100000000; 250 8 15 4480000000; 268 16 6 4880000000; 287 21 58 5310000000; 308 2 27 5760000000"
const ABSOLUTE_TABLE := "1 1 50 50; 100 1.02K 77.24K 2.40M; 200 5.99K 610.39K 31.29M; 300 17.16K 1.50M 133.84M; 400 38.39K 2.86M 348.64M; 500 74.22K 4.70M 723.03M; 600 126.84K 7.05M 1.31B; 700 198.06K 9.94M 2.15B; 800 289.48K 13.39M 3.32B; 900 402.57K 17.41M 4.86B; 1000 538.72K 22.03M 6.82B; 1100 699.24K 27.24M 9.29B; 1200 885.36K 33.08M 12.30B; 1300 1.10M 39.54M 15.93B; 1400 1.34M 46.64M 20.24B; 1500 1.62M 54.40M 25.29B; 1600 1.94M 62.82M 31.15B; 1700 2.30M 71.92M 37.88B; 1800 2.70M 81.70M 45.56B; 1900 3.14M 92.17M 54.25B; 2000 3.65M 103.33M 64.03B; 2100 4.21M 115.21M 74.96B; 2200 4.84M 127.81M 87.11B; 2300 5.53M 141.13M 100.56B; 2400 6.29M 155.18M 115.37B; 2500 7.13M 169.97M 131.63B; 2600 8.04M 185.50M 149.40B; 2700 9.07M 201.79M 168.77B; 2800 10.22M 218.84M 189.81B; 2900 11.50M 236.66M 212.58B; 3000 12.92M 255.24M 237.18B; 3100 14.50M 274.61M 263.68B; 3200 16.23M 294.75M 292.15B; 3300 18.12M 315.69M 322.67B; 3400 20.19M 337.42M 355.33B; 3500 22.43M 359.96M 390.21B; 3600 24.85M 383.30M 427.37B; 3700 27.45M 407.45M 466.92B; 3800 30.25M 432.42M 508.92B; 3900 33.24M 458.20M 553.45B; 4000 36.44M 484.82M 600.61B; 4100 39.83M 512.27M 650.47B; 4200 43.43M 540.55M 703.12B; 4300 47.25M 569.67M 758.64B; 4400 51.28M 599.64M 817.11B; 4500 55.53M 630.46M 878.63B; 4600 60.01M 662.13M 943.26B; 4700 64.71M 694.66M 1.01T; 4800 69.64M 728.06M 1.08T; 4900 74.81M 762.32M 1.16T; 5000 80.21M 797.45M 1.23T"
const THORN_PRICES := "60 85 117 157 206 264 331 409 497 596 706 828 961 1.11K 1.26K 1.43K 1.62K 1.81K 2.02K 2.24K 2.47K 2.72K 2.98K 3.26K 3.54K 3.85K 4.16K 4.49K 4.84K 5.20K 5.57K 5.96K 6.36K 6.78K 7.22K 7.66K 8.13K 8.61K 9.10K 9.61K 10.14K 10.68K 11.24K 11.81K 12.40K 13.00K 13.62K 14.26K 14.92K 15.59K 16.76K 17.48K 18.22K 18.98K 19.76K 20.55K 21.36K 22.19K 23.04K 23.90K 24.78K 25.68K 26.59K 27.53K 28.48K 29.45K 30.44K 31.44K 32.47K 33.51K 34.57K 35.65K 36.75K 37.87K 39.00K 42.16K 43.39K 44.64K 45.92K 47.21K 48.52K 49.85K 51.19K 52.57K 53.95K 55.37K 56.79K 58.25K 59.72K 61.21K 62.72K 64.25K 65.80K 67.38K 68.97K 70.59K 72.22K 73.88K 75.55K"
const KNOCK_PRICES := "80 113 154 205 267 342 429 530 645 775 920 1.08K 1.26K 1.45K 1.66K 1.89K 2.13K 2.39K 2.67K 2.97K 3.29K 3.62K 3.97K 4.35K 4.74K 5.15K 5.59K 6.04K 6.51K 7.00K 7.52K 8.05K 8.61K 9.19K 9.79K 10.41K 11.05K 11.72K 12.40K 13.11K 13.84K 14.60K 15.37K 16.17K 17.00K 17.84K 18.71K 19.61K 20.52K 21.46K 23.10K 24.12K 25.16K 26.23K 27.32K 28.44K 29.59K 30.75K 31.95K 33.17K 34.42K 35.69K 36.99K 38.31K 39.67K 41.04K 42.45K 43.88K 45.34K 46.82K 48.34K 49.87K 51.44K 53.03K 54.66K 59.12K 60.88K 62.67K 64.49K 66.33K"
const FORCE_PRICES := "80 113 154 206 269 346 436 540 659 794 945 1.11K 1.30K 1.50K 1.72K 1.96K 2.22K 2.50K 2.79K 3.11K 3.45K 3.80K 4.18K 4.58K 5.00K 5.44K 5.90K 6.39K 6.90K 7.43K 7.98K 8.55K 9.15K 9.78K 10.42K 11.09K 11.79K 12.50K 13.25K 14.01K"
const ORB_SPEED_PRICES := "125 163 214 283 374 490 635 811 1.02K 1.27K 1.55K 1.87K 2.24K 2.65K 3.11K 3.61K 4.17K 4.77K 5.43K 6.14K 6.91K 7.73K 8.61K 9.56K 10.56K 11.63K 12.76K 13.95K 15.21K 16.54K 17.93K 19.40K 20.94K 22.55K 24.23K 25.99K 27.82K 29.73K"
const SHOCK_PRICES := "250 314 397 512 667 874 1.14K 1.47K 1.88K 2.37K 2.96K 3.63K 4.41K 5.31K 6.31K 7.44K 8.70K 10.09K 11.62K 13.30K 15.13K 17.11K 19.26K 21.58K 24.07K 26.74K 29.59K 32.63K 35.86K 39.29K 42.93K 46.77K 50.83K 55.10K 59.60K 64.33K 69.29K 74.48K 79.92K 85.60K"
# Days, hours, minutes and coins for each level.
const ORB_RESEARCH := {"orb_speed": "0 1 19 15000; 0 3 1 22500; 0 4 52 105740; 0 7 8 474530; 0 10 10 1500000; 0 14 17 3700000; 0 19 56 7780000; 1 3 31 14620000; 1 13 32 25250000; 2 2 28 40900000; 2 18 50 62990000; 3 15 12 93080000; 4 16 7 132970000; 5 22 10 184610000; 7 9 59 250140000; 9 4 12 331900000; 11 5 26 432430000; 13 14 22 554440000; 16 7 40 700850000; 19 10 4 874760000",
	"orb_boss": "1 3 46 800000000; 1 12 7 1210000000; 1 20 40 1670000000; 2 5 47 2330000000; 2 15 58 3370000000; 3 3 49 5060000000; 3 18 5 7730000000; 4 11 32 11730000000; 5 9 6 17510000000; 6 11 45 25540000000",
	"extra_adjust": "2 1 59 1500000", "extra_orbs": "1 14 53 25000000; 5 18 53 900000000",
	"shock_size": "0 2 46 100000; 0 6 41 119000; 0 10 47 314980; 0 15 31 1250000; 0 21 23 4020000; 1 5 8 10270000; 1 15 34 22340000; 2 5 37 43210000; 3 0 21 76610000; 4 0 54 127020000; 5 8 31 199720000; 7 0 32 300800000; 9 2 24 437210000; 11 15 38 616750000; 14 17 48 848140000; 18 10 38 1140000000; 22 19 52 1510000000; 27 23 21 1950000000; 33 23 0 2500000000; 40 20 49 3150000000"}
const STEAL_PRICES := "60 86 119 162 215 279 356 445 547 663 793 937 1.10K 1.27K 1.46K 1.67K 1.89K 2.13K 2.38K 2.66K 2.95K 3.25K 3.58K 3.92K 4.28K 4.66K 5.06K 5.47K 5.91K 6.36K 6.84K 7.33K 7.84K 8.38K 8.93K 9.50K 10.10K 10.71K 11.35K 12.00K 12.68K 13.37K 14.09K 14.83K 15.59K 16.38K 17.18K 18.01K 18.86K 19.73K 21.24K 22.18K 23.15K 24.14K 25.15K 26.19K 27.25K 28.33K 29.44K 30.57K 31.73K 32.90K 34.11K 35.34K 36.59K 37.87K 39.17K 40.50K 41.85K 43.23K 44.63K 46.06K 47.51K 48.99K 50.50K 54.63K 56.26K 57.92K 59.61K 61.32K"
const STEAL_VALUES := "0.10 0.20 0.29 0.39 0.48 0.57 0.67 0.75 0.84 0.93 1.02 1.10 1.18 1.26 1.34 1.42 1.50 1.58 1.65 1.73 1.80 1.87 1.94 2.01 2.08 2.15 2.22 2.28 2.35 2.41 2.47 2.53 2.59 2.65 2.71 2.77 2.82 2.88 2.93 2.99 3.04 3.09 3.14 3.19 3.24 3.29 3.33 3.38 3.43 3.47 3.51 3.56 3.60 3.64 3.68 3.72 3.76 3.80 3.83 3.87 3.91 3.94 3.98 4.01 4.04 4.08 4.11 4.14 4.17 4.20 4.23 4.26 4.28 4.31 4.34 4.36 4.39 4.41 4.44 4.46"
const REND_TABLE := "1 600.00M 0; 10 627.21M 6.14B; 20 664.96M 12.60B; 30 748.89M 19.64B; 40 977.40M 28.21B; 50 3.07B 53.14B; 60 5.60B 96.76B; 70 10.20B 175.79B; 80 19.09B 322.37B; 90 65.35B 843.44B; 100 107.13B 1.71T; 110 182.16B 3.22T; 120 276.67B 5.53T; 130 1.37T 16.56T; 140 1.96T 33.35T; 150 2.74T 57.06T; 160 4.35T 95.00T; 170 17.50T 249.08T; 180 27.97T 476.96T; 190 36.39T 801.50T; 200 46.70T 1.22q; 210 177.67T 2.82q; 220 222.82T 4.84q; 230 276.64T 7.36q; 240 340.31T 10.47q; 250 1.66q 25.68q; 260 2.01q 44.16q; 270 2.41q 66.44q; 280 2.88q 93.10q; 290 17.09q 251.67q; 299 19.83q 418.97q"
const REND_RESEARCH := "3 11 19 200000000000; 4 1 14 240000000000; 4 15 12 280010000000; 5 5 13 320030000000; 5 19 17 360100000000; 6 9 26 400230000000; 6 23 40 440450000000; 7 13 57 480810000000; 8 4 19 521350000000; 8 18 46 562110000000; 9 9 18 603150000000; 9 23 54 644530000000; 10 14 36 686310000000; 11 5 22 728550000000; 11 20 14 771330000000; 12 11 11 814730000000; 13 2 13 858820000000; 13 17 20 903700000000; 14 8 33 949440000000; 14 23 52 996160000000; 15 15 16 1040000000000; 16 6 45 1090000000000; 16 22 21 1140000000000; 17 14 2 1190000000000; 18 5 48 1250000000000; 18 21 41 1300000000000; 19 13 39 1360000000000; 20 5 44 1420000000000; 20 21 54 1480000000000; 21 14 10 1540000000000"
const MULTISHOT_PRICES := "60 103 156 220 299 392 501 627 770 932 1.11K 1.31K 1.54K 1.78K 2.04K 2.33K 2.64K 2.97K 3.32K 3.70K 4.10K 4.53K 4.98K 5.45K 5.96K 6.49K 7.04K 7.62K 8.23K 8.86K 9.53K 10.22K 10.94K 11.68K 12.46K 13.26K 14.10K 14.96K 15.85K 16.77K 17.73K 18.71K 19.72K 20.77K 21.84K 22.95K 24.09K 25.26K 26.46K 27.70K 29.83K 31.17K 32.54K 33.95K 35.39K 36.86K 38.37K 39.91K 41.49K 43.10K 44.75K 46.44K 48.16K 49.91K 51.71K 53.53K 55.40K 57.30K 59.24K 61.21K 63.22K 65.27K 67.36K 69.48K 71.65K 77.54K 79.89K 82.28K 84.71K 87.18K 89.69K 92.24K 94.83K 97.46K 100.14K 102.86K 105.61K 108.41K 111.25K 114.14K 117.06K 120.03K 123.04K 126.09K 129.19K 132.32K 135.51K 138.73K 142.00K"
# Damage / metre: level, value, price as the game writes it, coins in total.
const METRE_TABLE := [[1, 0.00079, "50", 0], [10, 0.00742, "691", 2.99e3], [20, 0.01376, "2.78K", 2.002e4], [30, 0.01913, "6.63K", 6.741e4], [40, 0.02365, "12.46K", 1.6407e5],
	[50, 0.02741, "20.43K", 3.3066e5], [60, 0.0305, "31.59K", 5.971e5], [70, 0.033, "44.59K", 9.8241e5], [80, 0.035, "63.15K", 1.53e6], [90, 0.037, "82.27K", 2.26e6], [100, 0.039, "104.25K", 3.2e6],
	[110, 0.041, "558.08K", 8.29e6], [120, 0.043, "3.39M", 3.946e7], [130, 0.045, "27.32M", 2.7905e8], [140, 0.047, "193.70M", 2.08e9], [150, 0.049, "1.36B", 1.476e10], [160, 0.051, "10.93B", 1.1731e11],
	[170, 0.053, "75.20B", 8.2542e11], [180, 0.055, "621.08B", 6.2e12], [190, 0.057, "4.21T", 4.61e13], [200, 0.059, "28.36T", 3.156e14]]
# Damage / metre research: level, days, hours, minutes, coins.
const METRE_RESEARCH := "1 0 0 0 40; 2 0 0 6 81; 3 0 0 16 188; 4 0 0 31 408; 5 0 0 52 782; 6 0 1 20 1340; 7 0 1 56 2130; 8 0 2 39 3180; 9 0 3 31 4510; 10 0 4 32 6170; 11 0 5 43 8180; 12 0 7 3 10560; 13 0 8 34 13360; 14 0 10 15 16580; 15 0 12 7 20270; 16 0 14 10 24450; 17 0 16 25 29140; 18 0 18 52 34370; 19 0 21 31 40160; 20 1 0 22 46540; 21 1 3 27 53540; 22 1 6 44 61170; 23 1 10 14 69460; 24 1 13 58 78440; 25 1 17 56 88120; 26 1 22 7 98540; 27 2 2 33 109700; 28 2 7 13 121650; 29 2 12 8 134390; 30 2 17 18 147950; 31 2 22 43 162350; 32 3 4 23 177620; 33 3 10 19 193780; 34 3 16 30 210830; 35 3 22 57 228820; 36 4 5 40 247760; 37 4 12 40 267660; 38 4 19 55 288560; 39 5 3 28 310470; 40 5 11 17 333400; 41 5 19 24 357390; 42 6 3 47 382450; 43 6 12 28 408600; 44 6 21 26 435870; 45 7 6 42 464260; 46 7 16 16 493810; 47 8 2 7 524530; 48 8 12 17 556430; 49 8 22 45 589550; 50 9 9 32 623890; 51 9 20 37 659490; 52 10 8 0 696340; 53 10 19 43 734490; 54 11 7 45 773940; 55 11 20 6 814710; 56 12 8 46 856830; 57 12 21 46 900300; 58 13 11 5 945160; 59 14 0 45 991410; 60 14 14 44 1040000; 61 15 5 3 1090000; 62 15 19 42 1140000; 63 16 10 41 1190000; 64 17 2 1 1240000; 65 17 17 42 1300000; 66 18 9 43 1360000; 67 19 2 5 1410000; 68 19 18 48 1470000; 69 20 11 52 1530000; 70 21 5 17 1600000; 71 21 23 4 1660000; 72 22 17 12 1730000; 73 23 11 41 1800000; 74 24 6 33 1870000; 75 25 1 46 1940000; 76 25 21 21 2010000; 77 26 17 18 2080000; 78 27 13 37 2160000; 79 28 10 18 2240000; 80 29 7 22 2320000; 81 30 4 48 2400000; 82 31 2 37 2480000; 83 32 0 49 2570000; 84 32 23 24 2650000; 85 33 22 21 2740000; 86 34 21 42 2830000; 87 35 21 26 2930000; 88 36 21 33 3020000; 89 37 22 3 3120000; 90 38 22 57 3220000; 91 40 0 15 3320000; 92 41 1 56 3420000; 93 42 4 1 3520000; 94 43 6 30 3630000; 95 44 9 23 3740000; 96 45 12 40 3850000; 97 46 16 22 3960000; 98 47 20 27 4070000; 99 49 0 58 4190000"
const CRIT_CHANCE_PRICES := "50 76 109 153 206 271 349 439 542 659 790 935 1.10K 1.27K 1.46K 1.67K 1.89K 2.13K 2.39K 2.66K 2.95K 3.26K 3.58K 3.93K 4.29K 4.67K 5.06K 5.48K 5.92K 6.37K 6.84K 7.33K 7.85K 8.38K 8.93K 9.50K 10.09K 10.70K 11.33K 11.99K 12.66K 13.35K 14.07K 14.81K 15.56K 16.34K 17.14K 17.96K 18.81K 19.67K 21.17K 22.11K 23.07K 24.05K 25.06K 26.08K 27.14K 28.21K 29.31K 30.43K 31.58K 32.75K 33.94K 35.16K 36.40K 37.66K 38.95K 40.27K 41.61K 42.97K 44.36K 45.77K 47.21K 48.67K 50.16K 54.26K 55.87K 57.52K 59.18K"
# Critical factor, from Ciaran: level, value, price and total.
const CRIT_FACTOR_TABLE := "1 1.30 50 0; 10 2.20 593 2.65K; 20 3.20 2.28K 16.80K; 30 4.20 5.34K 55.23K; 40 5.20 9.92K 132.54K; 50 6.20 16.15K 264.61K; 60 7.20 24.82K 474.46K; 70 8.20 34.88K 776.42K; 80 9.20 49.21K 1.20M; 90 10.20 63.90K 1.77M; 100 11.20 80.75K 2.50M; 110 12.20 646.85K 8.40M; 120 13.20 6.28M 66.14M; 130 14.20 88.28M 841.09M; 140 15.20 1.41B 13.92B; 150 16.20 26.24B 259.20B"
# Critical factor research, from Ciaran: level, days, hours, minutes, coins.
const CRIT_FACTOR_RESEARCH := """1 0 0 0 30; 2 0 0 6 71; 3 0 0 16 178; 4 0 0 31 398; 5 0 0 52 772; 6 0 1 20 1340; 7 0 1 56 2120; 8 0 2 39 3170; 9 0 3 31 4510; 10 0 4 32 6170; 11 0 5 43 8170; 12 0 7 3 10560; 13 0 8 34 13350; 14 0 10
15 16580; 15 0 12 7 20270; 16 0 14 10 24440; 17 0 16 25 29130; 18 0 18 52 34360; 19 0 21 31 40160; 20 1 0 22 46540; 21 1 3 26 53530; 22 1 6 44 61160; 23 1 10 14 69460; 24 1 13 58 78430; 25 1 17 56
88120; 26 1 22 7 98530; 27 2 2 33 109700; 28 2 7 13 121650; 29 2 12 8 134390; 30 2 17 18 147950; 31 2 22 43 162350; 32 3 4 23 177620; 33 3 10 18 193780; 34 3 16 30 210830; 35 3 22 57 228820; 36 4 5 40
247760; 37 4 12 40 267660; 38 4 19 55 288560; 39 5 3 28 310470; 40 5 11 17 333400; 41 5 19 24 357390; 42 6 3 47 382450; 43 6 12 28 408600; 44 6 21 26 435870; 45 7 6 42 464260; 46 7 16 15 493810; 47 8
2 7 524530; 48 8 12 17 556430; 49 8 22 45 589550; 50 9 9 31 623890; 51 9 20 37 659490; 52 10 8 0 696340; 53 10 19 43 734490; 54 11 7 45 773940; 55 11 20 6 814710; 56 12 8 46 856830; 57 12 21 46
900300; 58 13 11 5 945160; 59 14 0 44 991410; 60 14 14 43 1040000; 61 15 5 3 1090000; 62 15 19 42 1140000; 63 16 10 41 1190000; 64 17 2 1 1240000; 65 17 17 42 1300000; 66 18 9 43 1360000; 67 19 2 5
1410000; 68 19 18 48 1470000; 69 20 11 52 1530000; 70 21 5 17 1600000; 71 21 23 4 1660000; 72 22 17 12 1730000; 73 23 11 41 1800000; 74 24 6 32 1870000; 75 25 1 46 1940000; 76 25 21 20 2010000; 77 26
17 18 2080000; 78 27 13 37 2160000; 79 28 10 18 2240000; 80 29 7 22 2320000; 81 30 4 48 2400000; 82 31 2 37 2480000; 83 32 0 49 2570000; 84 32 23 24 2650000; 85 33 22 21 2740000; 86 34 21 42 2830000;
87 35 21 26 2930000; 88 36 21 33 3020000; 89 37 22 3 3120000; 90 38 22 57 3220000; 91 40 0 15 3320000; 92 41 1 56 3420000; 93 42 4 1 3520000; 94 43 6 30 3630000; 95 44 9 23 3740000; 96 45 12 40
3850000; 97 46 16 22 3960000; 98 47 20 27 4070000; 99 49 0 57 4190000"""
const ATTACK_SPEED_PRICES := "30 56 92 140 200 274 363 467 588 725 879 1.05K 1.24K 1.45K 1.68K 1.92K 2.19K 2.47K 2.78K 3.11K 3.45K 3.82K 4.21K 4.62K 5.06K 5.51K 5.99K 6.49K 7.01K 7.56K 8.13K 8.72K 9.34K 9.98K 10.64K 11.33K 12.05K 12.78K 13.55K 14.33K 15.15K 15.98K 16.85K 17.73K 18.65K 19.59K 20.56K 21.55K 22.57K 23.61K 25.43K 26.56K 27.72K 28.90K 30.12K 31.36K 32.63K 33.93K 35.26K 36.62K 38.01K 39.42K 40.87K 42.34K 43.84K 45.37K 46.94K 48.53K 50.15K 51.80K 53.48K 55.19K 56.93K 58.70K 60.50K 65.45K 67.41K 69.40K 71.42K 73.47K 75.56K 77.68K 79.83K 82.01K 84.23K 86.48K 88.76K 91.08K 93.43K 95.81K 98.23K 100.68K 103.17K 105.69K 108.24K 110.83K 113.45K 116.11K 118.80K"
# Level, value, price and total for Workshop Damage, from Ciaran.
const DAMAGE_TABLE := """
1 6 30 0; 100 1.05K 80.73K 2.50M; 200 3.64K 643.07K 32.86M; 300 7.77K 1.59M 141.20M; 400 13.44K 3.03M 368.88M; 500 20.65K 5.00M 766.77M;
600 29.40K 7.52M 1.39B; 700 39.69K 10.61M 2.29B; 800 51.52K 14.32M 3.54B; 900 64.89K 18.64M 5.18B; 1000 79.80K 23.60M 7.29B; 1100 97.55K 29.21M 9.93B;
1200 119.74K 35.50M 13.16B; 1300 146.60K 42.47M 17.06B; 1400 178.27K 50.14M 21.69B; 1500 214.84K 58.53M 27.12B; 1600 257.99K 67.63M 33.42B; 1700 309.86K 77.47M 40.68B;
1800 370.86K 88.05M 48.95B; 1900 441.24K 99.39M 58.32B; 2000 521.19K 111.49M 68.87B; 2100 613.22K 124.36M 80.66B; 2200 720.92K 138.02M 93.78B; 2300 845.27K 152.48M 108.30B;
2400 986.89K 167.73M 124.32B; 2500 1.15M 183.79M 141.89B; 2600 1.33M 200.67M 161.12B; 2700 1.53M 218.37M 182.07B; 2800 1.77M 236.91M 204.84B; 2900 2.04M 256.28M 229.50B;
3000 2.34M 276.51M 256.14B; 3100 2.68M 297.58M 284.85B; 3200 3.07M 319.52M 315.71B; 3300 3.52M 342.32M 348.80B; 3400 4.02M 365.99M 384.22B; 3500 4.59M 390.55M 422.06B;
3600 5.24M 415.99M 462.39B; 3700 5.97M 442.32M 505.31B; 3800 6.82M 469.55M 550.91B; 3900 7.77M 497.69M 599.28B; 4000 8.85M 526.73M 650.51B; 4100 10.05M 556.69M 704.69B;
4200 11.42M 587.56M 761.91B; 4300 12.95M 619.37M 822.26B; 4400 14.66M 652.10M 885.84B; 4500 16.55M 685.77M 952.74B; 4600 18.64M 720.38M 1.02T; 4700 20.93M 755.93M 1.10T;
4800 23.42M 792.44M 1.17T; 4900 26.13M 829.90M 1.26T; 5000 29.05M 868.32M 1.34T; 5100 32.19M 1.82B 1.52T; 5200 35.56M 3.79B 1.89T; 5300 39.16M 7.92B 2.66T;
5400 42.99M 16.51B 4.28T; 5500 47.06M 43.00B 8.50T; 5600 51.37M 111.93B 19.47T; 5700 55.93M 291.14B 48.02T; 5800 60.74M 756.76B 122.26T; 5900 65.80M 1.97T 315.16T;
6000 71.11M 5.10T 816.09T;
"""


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, what: String) -> void:
	if condition:
		print("PASS  ", what)
	else:
		failures += 1
		print("FAIL  ", what)


func wait_seconds(seconds: float) -> void:
	for i in roundi(seconds * 60):
		await process_frame


func send(event: InputEvent) -> void:
	for pressed in [true, false]:
		var copy := event.duplicate()
		copy.pressed = pressed
		Input.parse_input_event(copy)
		Input.flush_buffered_events()
		await process_frame


func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	await send(event)


func press_pad(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	await send(event)


func _run() -> void:
	var prefs: Node = root.get_node("Prefs")
	prefs.path = "user://test_tower_settings.cfg"
	DirAccess.remove_absolute(prefs.path)
	prefs.load_settings()

	_upgrade_checks()
	_wave_checks()
	_fight_checks()
	_card_checks()
	_lab_checks()
	_save_checks()
	_mission_checks()
	_store_checks()
	_tier_checks()
	_weapon_checks()
	_orb_checks()
	_perk_checks()
	_module_checks()
	_module_run_checks()
	_far_shot_checks()
	_range_checks()
	_full_run_checks()
	await _screen_checks()
	await _start_menu_checks()

	DirAccess.remove_absolute(prefs.path)
	print("\n", "ALL PASSED: " if failures == 0 else "SOME FAILED: ", failures, " failed")
	quit(1 if failures > 0 else 0)


func prefs_node() -> Node:
	return root.get_node("Prefs")


## A game with nothing on the field and no more enemies coming this wave.
func quiet_rules() -> TowerRules:
	var rules := TowerRules.new(1)
	rules._to_spawn.clear()
	return rules


func run_for(rules: TowerRules, seconds: float) -> Array:
	var seen: Array = []
	for i in roundi(seconds * 60):
		seen.append_array(rules.step(FRAME))
	return seen


# --- Upgrades ---

func _upgrade_checks() -> void:
	# Ciaran's Workshop screenshots: upgrade, level, what the Lab and cards
	# multiplied it by, value shown and price of the next level.
	for row in [["defence", 17, 1.0, "8.5%", 2020], ["defence_flat", 26, 1.21, "55", 3829], ["thorns", 25, 1.0, "25%", 3843], ["cash_bonus", 10, 1.2, "×1.32", 816], ["wave_cash", 9, 1.0, "$36", 674],
			["coin_bonus", 24, 1.0, "×1.24", 5857], ["wave_coins", 29, 1.1, "33", 8841], ["free_defence", 12, 1.0, "6%", 1528], ["free_utility", 33, 1.0, "16.5%", 11320], ["interest", 7, 1.0, "0.42%", 881],
			["damage", 1, 1.0, "6", 55], ["health", 1, 1.0, "10", 55], ["regen", 1, 1.0, "0.04/s", 55]]:
		var shown := GameSettings.tower_format(GameSettings.tower_value(row[0], row[1]) * row[2], GameSettings.TOWER_UPGRADES[row[0]]["format"])
		var asked := GameSettings.tower_coin_cost(row[0], row[1])
		check(shown == row[3] and absf(asked / float(row[4]) - 1.0) < 0.003, "%s at %s costs %d coins, as in the screenshot (%s, %d)" % [row[0], row[3], row[4], shown, asked])

	# Ciaran's table for Damage: level, value, price of that level, coins in total.
	var paid := 0.0
	var rows_right := 0
	var up_to := 0
	for row in DAMAGE_TABLE.split(";", false):
		var cells := row.strip_edges().split(" ")
		if cells.size() < 4:
			continue
		while up_to < int(cells[0]):
			paid += GameSettings.tower_coin_cost("damage", up_to)
			up_to += 1
		var unit: float = {"K": 1e3, "M": 1e6, "B": 1e9, "T": 1e12}.get(cells[3].right(1), 1.0)
		var good := GameSettings.tower_number(GameSettings.tower_value("damage", up_to)) == cells[1] and GameSettings.tower_number(GameSettings.tower_coin_cost("damage", up_to - 1)) == cells[2] \
			and (up_to == 1 or absf(paid / (cells[3].to_float() * unit) - 1.0) < 0.005)
		rows_right += int(good)
		if not good:
			print("  Damage level %s is %s, %s, %s" % [cells[0], GameSettings.tower_value("damage", up_to), GameSettings.tower_coin_cost("damage", up_to - 1), paid])
	check(rows_right == 61, "every row of Ciaran's Damage table matches (%d of 61)" % rows_right)

	# And for Attack speed: every price, some totals, and 0.05 more each level.
	var speed_prices := ATTACK_SPEED_PRICES.strip_edges().split(" ")
	var speed_right := speed_prices.size() == 99
	var speed_paid := 0.0
	for i in speed_prices.size():
		var asked := GameSettings.tower_coin_cost("attack_speed", i)
		speed_paid += asked
		speed_right = speed_right and GameSettings.tower_number(asked) == speed_prices[i] and is_equal_approx(GameSettings.tower_value("attack_speed", i + 1), 1.0 + 0.05 * (i + 1))
		if {10: 2940.0, 50: 378510.0, 75: 1.42e6, 99: 3.6e6}.has(i + 1):
			speed_right = speed_right and absf(speed_paid / {10: 2940.0, 50: 378510.0, 75: 1.42e6, 99: 3.6e6}[i + 1] - 1.0) < 0.005
	check(speed_right, "every row of Ciaran's Attack speed table matches")

	# Critical chance: every price, up to 80%. Critical factor: every 10th level.
	var crit_prices := CRIT_CHANCE_PRICES.split(" ")
	var crit_right := crit_prices.size() == 79
	for i in crit_prices.size():
		crit_right = crit_right and GameSettings.tower_number(GameSettings.tower_coin_cost("crit_chance", i)) == crit_prices[i] and is_equal_approx(GameSettings.tower_value("crit_chance", i + 1), 0.02 + 0.01 * i)
	check(crit_right, "every row of Ciaran's Critical chance table matches")
	var range_prices := RANGE_PRICES.split(" ")
	var range_right := range_prices.size() == 79
	for i in range_prices.size():
		range_right = range_right and GameSettings.tower_number(GameSettings.tower_coin_cost("range", i)) == range_prices[i] \
			and GameSettings.tower_format(GameSettings.tower_value("range", i + 1), "range") == ("%.1f" % (30.5 + 0.5 * i)).trim_suffix(".0") + " m"
	check(range_right, "every row of Ciaran's Range table matches, 30.5 m to 69.5 m")
	var shot_prices := MULTISHOT_PRICES.split(" ")
	var shot_right := shot_prices.size() == 99 and GameSettings.TOWER_UPGRADES["multishot"]["max"] == 99
	for i in shot_prices.size():
		shot_right = shot_right and GameSettings.tower_number(GameSettings.tower_coin_cost("multishot", i)) == shot_prices[i] and is_equal_approx(GameSettings.tower_value("multishot", i + 1), 0.005 * (i + 1))
	check(shot_right, "every row of Ciaran's Multishot chance table matches")
	var rapid_prices := RAPID_PRICES.split(" ")
	var rapid_right := rapid_prices.size() == 99 and GameSettings.TOWER_UPGRADES["rapid_chance"]["max"] == 85 and GameSettings.TOWER_UPGRADES["rapid_time"]["max"] == 99
	for i in 99:
		for id: String in ["rapid_chance", "rapid_time"]:
			rapid_right = rapid_right and (i >= GameSettings.TOWER_UPGRADES[id]["max"] or GameSettings.tower_number(GameSettings.tower_coin_cost(id, i)) == rapid_prices[i])
		rapid_right = rapid_right and is_equal_approx(GameSettings.tower_value("rapid_chance", i + 1), 0.004 * (i + 1)) and GameSettings.tower_value_text("rapid_time", i + 1) == "%.2f s" % (0.65 + 0.05 * i)
	check(rapid_right, "every row of both his Rapid fire tables matches, up to 34% and 5.55 s")
	var bounce_prices := BOUNCE_PRICES.split(" ")
	var far_prices := BOUNCE_RANGE_PRICES.split(" ")
	var bounce_right: bool = GameSettings.TOWER_UPGRADES["bounce_chance"]["max"] == 85 and GameSettings.TOWER_UPGRADES["bounce_range"]["max"] == 60 and GameSettings.TOWER_UPGRADES["bounce_targets"]["max"] == 7
	for i in 85:
		bounce_right = bounce_right and GameSettings.tower_number(GameSettings.tower_coin_cost("bounce_chance", i)) == bounce_prices[i] and is_equal_approx(GameSettings.tower_value("bounce_chance", i + 1), 0.008 * (i + 1))
	for i in 60:
		bounce_right = bounce_right and GameSettings.tower_number(GameSettings.tower_coin_cost("bounce_range", i)) == far_prices[i] and GameSettings.tower_value_text("bounce_range", i + 1) == ("%.1f" % (2.1 + 0.1 * i)).trim_suffix(".0") + " m"
	for i in 7:
		bounce_right = bounce_right and GameSettings.tower_coin_cost("bounce_targets", i) == [700, 3000, 12000, 25000, 80000, 200000, 650000][i] and GameSettings.tower_value("bounce_targets", i + 1) == 2.0 + i
	check(bounce_right, "every row of his three Bounce shot tables matches")
	var units := {"K": 1e3, "M": 1e6, "B": 1e9, "T": 1e12, "q": 1e15}
	var coins_paid := 0.0
	var bought_levels := 0
	var health_rows := 0
	for row in HEALTH_TABLE.split("; "):
		var cells := row.split(" ")
		while bought_levels < int(cells[0]):
			coins_paid += GameSettings.tower_coin_cost("health", bought_levels)
			bought_levels += 1
		health_rows += int(GameSettings.tower_number(GameSettings.tower_value("health", bought_levels)) == cells[1] and GameSettings.tower_number(GameSettings.tower_coin_cost("health", bought_levels - 1)) == cells[2] \
			and (bought_levels == 1 or absf(coins_paid / (cells[3].to_float() * units.get(cells[3].right(1), 1.0)) - 1.0) < 0.005))
	check(health_rows == 61, "every row of Ciaran's Health table matches (%d of 61)" % health_rows)
	coins_paid = 0.0
	bought_levels = 0
	var regen_rows := 0
	for row in REGEN_TABLE.split("; "):
		var cells := row.split(" ")
		while bought_levels < int(cells[0]):
			coins_paid += GameSettings.tower_coin_cost("regen", bought_levels)
			bought_levels += 1
		regen_rows += int(GameSettings.tower_number(GameSettings.tower_value("regen", bought_levels)) == cells[1] and GameSettings.tower_number(GameSettings.tower_coin_cost("regen", bought_levels - 1)) == cells[2] \
			and absf(coins_paid / (cells[3].to_float() * units[cells[3].right(1)]) - 1.0) < 0.005)
	check(regen_rows == 60 and GameSettings.tower_number(GameSettings.tower_value("regen", 1)) == "0", "every row of Ciaran's Health regen table matches (%d of 60)" % regen_rows)
	var same_research := true
	for i in 100:
		for id: String in ["health", "regen", "defence_flat"]:
			same_research = same_research and GameSettings.tower_lab_cost(id, i) == GameSettings.tower_lab_cost("damage", i) and GameSettings.tower_lab_time(id, i, 0) == GameSettings.tower_lab_time("damage", i, 0) and GameSettings.tower_lab_text(id, i + 1) == "×%.2f" % (1.03 + 0.03 * i)
	check(same_research, "Health, Health regen and Defence absolute research goes from ×1.03 to ×4.00, at the same prices and times as Damage")
	coins_paid = 0.0
	bought_levels = 0
	var absolute_rows := 0
	for row in ABSOLUTE_TABLE.split("; "):
		var cells := row.split(" ")
		while bought_levels < int(cells[0]):
			coins_paid += GameSettings.tower_coin_cost("defence_flat", bought_levels)
			bought_levels += 1
		absolute_rows += int(GameSettings.tower_number(GameSettings.tower_value("defence_flat", bought_levels)) == cells[1] and GameSettings.tower_number(GameSettings.tower_coin_cost("defence_flat", bought_levels - 1)) == cells[2] \
			and absf(coins_paid / (cells[3].to_float() * units.get(cells[3].right(1), 1.0)) - 1.0) < 0.005)
	check(absolute_rows == 51, "every row of Ciaran's Defence absolute table matches (%d of 51)" % absolute_rows)
	coins_paid = 0.0
	bought_levels = 0
	var rend_rows := 0
	for row in REND_TABLE.split("; "):
		var cells := row.split(" ")
		while bought_levels < int(cells[0]):
			coins_paid += GameSettings.tower_coin_cost("rend_chance", bought_levels)
			bought_levels += 1
		rend_rows += int(GameSettings.tower_number(GameSettings.tower_coin_cost("rend_chance", bought_levels - 1)) == cells[1] and GameSettings.tower_coin_cost("rend_factor", bought_levels - 1) == GameSettings.tower_coin_cost("rend_chance", bought_levels - 1) \
			and is_equal_approx(GameSettings.tower_value("rend_chance", bought_levels), 0.001 * (bought_levels + 1)) and is_equal_approx(GameSettings.tower_value("rend_factor", bought_levels), 0.001 * (bought_levels + 1)) \
			and (bought_levels == 1 or absf(coins_paid / (cells[2].to_float() * units[cells[2].right(1)]) - 1.0) < 0.007))
	check(rend_rows == 31 and GameSettings.TOWER_UPGRADES["rend_chance"]["max"] == 299 and GameSettings.TOWER_UPGRADES["rend_factor"]["max"] == 299, "every row of both Rend armour tables matches (%d of 31)" % rend_rows)
	var defence_prices := DEFENCE_PRICES.split(" ")
	var defence_right: bool = defence_prices.size() == 99 and GameSettings.TOWER_UPGRADES["defence"]["max"] == 99
	for i in 99:
		defence_right = defence_right and GameSettings.tower_number(GameSettings.tower_coin_cost("defence", i)) == defence_prices[i] and is_equal_approx(GameSettings.tower_value("defence", i + 1), 0.005 * (i + 1))
	check(defence_right, "every row of Ciaran's Defence % table matches")
	var thorn_prices := THORN_PRICES.split(" ")
	var thorns_right: bool = thorn_prices.size() == 99 and GameSettings.TOWER_UPGRADES["thorns"]["max"] == 99
	for i in 99:
		thorns_right = thorns_right and GameSettings.tower_number(GameSettings.tower_coin_cost("thorns", i)) == thorn_prices[i] and is_equal_approx(GameSettings.tower_value("thorns", i + 1), 0.01 * (i + 1))
	check(thorns_right, "every row of Ciaran's Thorn damage table matches")
	var steal_prices := STEAL_PRICES.split(" ")
	var steal_values := STEAL_VALUES.split(" ")
	var steal_right: bool = steal_prices.size() == 80 and steal_values.size() == 80 and GameSettings.TOWER_UPGRADES["life_steal"]["max"] == 80
	for i in 80:
		steal_right = steal_right and GameSettings.tower_number(GameSettings.tower_coin_cost("life_steal", i)) == steal_prices[i] and GameSettings.tower_value_text("life_steal", i + 1) == steal_values[i] + "%"
	check(steal_right, "every row of Ciaran's Life steal table matches")
	var knock_prices := KNOCK_PRICES.split(" ")
	var force_prices := FORCE_PRICES.split(" ")
	var knock_right: bool = knock_prices.size() == 80 and force_prices.size() == 40 and GameSettings.TOWER_UPGRADES["knockback"]["max"] == 80 and GameSettings.TOWER_UPGRADES["knockback_force"]["max"] == 40
	for i in 80:
		knock_right = knock_right and GameSettings.tower_number(GameSettings.tower_coin_cost("knockback", i)) == knock_prices[i] and is_equal_approx(GameSettings.tower_value("knockback", i + 1), 0.01 * (i + 1))
	for i in 40:
		knock_right = knock_right and GameSettings.tower_number(GameSettings.tower_coin_cost("knockback_force", i)) == force_prices[i] and is_equal_approx(GameSettings.tower_value("knockback_force", i + 1), 0.4 + 0.142 * (i + 1))
	check(knock_right and GameSettings.tower_value_text("knockback_force", 30) == "4.66" and GameSettings.tower_value_text("knockback_force", 40) == "6.08", "every price in both Knockback tables matches, up to a force of 6.08")
	for entry: Array in [["orb_speed", ORB_SPEED_PRICES, 38, 0.4, 0.15, 342980.0], ["orbs", "3.00K 20.00K 120.00K 350.00K", 4, 0.0, 1.0, 493000.0], ["shock_size", SHOCK_PRICES, 35, 0.6, 0.05, 600130.0], ["shock_time", SHOCK_PRICES, 40, 20.0, -0.15, 973740.0]]:
		var listed: PackedStringArray = entry[1].split(" ")
		var matching: bool = GameSettings.TOWER_UPGRADES[entry[0]]["max"] == entry[2] and listed.size() >= entry[2]
		var spent := 0.0
		for i in entry[2]:
			spent += GameSettings.tower_coin_cost(entry[0], i)
			matching = matching and GameSettings.tower_number(GameSettings.tower_coin_cost(entry[0], i)) == listed[i] and is_equal_approx(GameSettings.tower_value(entry[0], i + 1), entry[3] + entry[4] * (i + 1))
		check(matching and absf(spent / entry[5] - 1.0) < 0.001, "every row of Ciaran's %s table matches (%s in all)" % [GameSettings.TOWER_UPGRADES[entry[0]]["name"], GameSettings.tower_number(spent)])
	check(is_equal_approx(GameSettings.tower_enemy_mass("drifter", 525), 1.05) and is_equal_approx(GameSettings.tower_enemy_mass("bulwark", 50), 2.1) and is_equal_approx(GameSettings.tower_enemy_mass("drifter", 1525), 2.1), "enemies get heavier after wave 525")
	var super_prices := SUPER_CHANCE_PRICES.split(" ")
	var super_right: bool = super_prices.size() == 100 and GameSettings.TOWER_UPGRADES["super_chance"]["max"] == 100 and GameSettings.TOWER_UPGRADES["super_factor"]["max"] == 120
	for i in 100:
		super_right = super_right and GameSettings.tower_number(GameSettings.tower_coin_cost("super_chance", i)) == super_prices[i] and is_equal_approx(GameSettings.tower_value("super_chance", i + 1), 0.002 * (i + 1))
	check(super_right, "every row of his Super critical chance table matches")
	for row in SUPER_FACTOR_TABLE.split("; "):
		var cells := row.split(" ")
		var spent := 0.0
		for i in int(cells[0]):
			spent += GameSettings.tower_coin_cost("super_factor", i)
		check(GameSettings.tower_number(GameSettings.tower_coin_cost("super_factor", int(cells[0]) - 1)) == cells[1] and is_equal_approx(GameSettings.tower_value("super_factor", int(cells[0])), 1.2 + 0.1 * int(cells[0])) \
			and (float(cells[2]) == 0.0 or absf(spent / float(cells[2]) - 1.0) < 0.002), "Super critical factor level %s matches his table (total %s)" % [cells[0], GameSettings.format_number(spent)])
	var targets_right: bool = GameSettings.TOWER_UPGRADES["multishot_targets"]["max"] == 7 and GameSettings.tower_value("multishot_targets", 0) == 2.0
	for i in 7:
		targets_right = targets_right and GameSettings.tower_coin_cost("multishot_targets", i) == [450, 2000, 5000, 12500, 40000, 120000, 350000][i] and GameSettings.tower_value("multishot_targets", i + 1) == 3.0 + i
	check(targets_right, "every row of his Multishot targets table matches, from 2 up to 9")
	for row in METRE_TABLE:
		var spent := 0.0
		for i in row[0]:
			spent += GameSettings.tower_coin_cost("damage_metre", i)
		check(is_equal_approx(GameSettings.tower_value("damage_metre", row[0]), row[1]) and GameSettings.tower_number(GameSettings.tower_coin_cost("damage_metre", row[0] - 1)) == row[2] and (row[3] == 0 or absf(spent / row[3] - 1.0) < 0.004), \
			"Damage / metre level %d matches his table (%s, %s, total %s)" % [row[0], GameSettings.tower_value_text("damage_metre", row[0]), row[2], GameSettings.format_number(spent)])
	var metre_slows := true
	for i in range(1, 70): # to within the rounding
		metre_slows = metre_slows and GameSettings.tower_value("damage_metre", i + 1) - GameSettings.tower_value("damage_metre", i) <= GameSettings.tower_value("damage_metre", i) - GameSettings.tower_value("damage_metre", i - 1) + 0.0000101
	check(metre_slows, "each level adds less than the one before, up to 70")
	var factor_right := true
	var factor_paid := 0.0
	var factor_level := 0
	for row in CRIT_FACTOR_TABLE.split("; "):
		var cells := row.split(" ")
		while factor_level < int(cells[0]):
			factor_paid += GameSettings.tower_coin_cost("crit_factor", factor_level)
			factor_level += 1
		factor_right = factor_right and is_equal_approx(GameSettings.tower_value("crit_factor", factor_level), cells[1].to_float()) and GameSettings.tower_number(GameSettings.tower_coin_cost("crit_factor", factor_level - 1)) == cells[2]
		if factor_level > 1: # the table's first totals are 50 out
			var unit: float = {"K": 1e3, "M": 1e6, "B": 1e9}[cells[3].right(1)]
			factor_right = factor_right and absf(factor_paid / (cells[3].to_float() * unit) - 1.0) < (0.02 if factor_level == 10 else 0.002)
	check(factor_right and factor_level == 150, "every row of Ciaran's Critical factor table matches, totals too")

	# Cash prices in Ciaran's screenshots: upgrade, levels bought in the run, price.
	for row in [["damage", 27, 333], ["attack_speed", 17, 238], ["crit_chance", 22, 308], ["crit_factor", 28, 402], ["thorns", 34, 328], ["thorns", 51, 1010], ["thorns", 57, 1370], ["free_utility", 40, 1170], ["interest", 11, 77]]:
		var asked := GameSettings.tower_cash_cost(row[0], row[1])
		check(absf(asked / float(row[2]) - 1.0) < 0.006, "%s costs $%d after %d levels in a run (%d)" % [row[0], row[2], row[1], asked])

	# From the websites: level, value, price of that level, coins in total.
	for row in [["damage", 1, 6.0, 30, 0], ["damage", 100, 1050, 80730, 2.5e6], ["damage", 1000, 79800, 2.36e7, 7.29e9], ["damage", 3000, 2.34e6, 0, 2.5614e11], ["damage", 6000, 7.111e7, 5.1e12, 8.1609e14],
			["health", 1, 10.0, 30, 0], ["health", 100, 21560, 77220, 2.4e6], ["health", 500, 1.73e6, 4.7e6, 7.2302e8], ["health", 6000, 6.71e9, 4.68e12, 0], ["regen", 100, 269, 77220, 2.4e6], ["regen", 1000, 1.12e6, 2.203e7, 6.82e9],
			["defence_flat", 1, 1.0, 50, 0], ["defence_flat", 100, 1020, 77240, 2.4e6], ["defence_flat", 5000, 8.021e7, 7.9745e8, 1.23e12], ["attack_speed", 99, 5.95, 118800, 3.6e6], ["crit_chance", 79, 0.8, 59180, 1.41e6],
			["crit_factor", 100, 11.2, 80750, 2.5e6], ["range", 79, 0, 61400, 1.46e6], ["multishot", 99, 0.495, 142000, 4.26e6], ["defence", 99, 0.495, 90730, 2.77e6], ["thorns", 99, 0.99, 0, 2.33e6], ["life_steal", 80, 0.0446, 61320, 1.48e6],
			["knockback", 80, 0.8, 0, 1.6e6], ["cash_bonus", 149, 2.49, 352360, 1.482e7], ["wave_cash", 149, 596, 352360, 1.482e7], ["coin_bonus", 149, 2.49, 467980, 1.947e7], ["wave_coins", 149, 150, 467980, 1.947e7],
			["free_attack", 99, 0.495, 0, 4.05e6], ["interest", 99, 0.0594, 252470, 7.36e6], ["package_chance", 60, 0.3, 2.54e7, 3.2128e8], ["recovery", 300, 1.34, 0, 1.33e12]]:
		var id: String = row[0]
		var level: int = row[1]
		var total := 0.0
		for i in level:
			total += GameSettings.tower_coin_cost(id, i)
		check((row[2] == 0 or absf(GameSettings.tower_value(id, level) / row[2] - 1.0) < 0.01) and (row[3] == 0 or absf(GameSettings.tower_coin_cost(id, level - 1) / float(row[3]) - 1.0) < 0.005) \
			and (row[4] == 0 or absf(total / row[4] - 1.0) < 0.1), "%s level %d matches what we looked up (%s, total %s)" % [id, level, GameSettings.tower_value_text(id, level), GameSettings.format_number(total)])
	for id: String in GameSettings.TOWER_UPGRADES:
		var climbs := true
		for i in GameSettings.TOWER_UPGRADES[id]["max"] - 1:
			climbs = climbs and (GameSettings.tower_value(id, i + 1) > GameSettings.tower_value(id, i)) == (id != "shock_time") and GameSettings.tower_coin_cost(id, i + 1) >= GameSettings.tower_coin_cost(id, i)
		check(climbs, "%s and its price climb at every level" % id)

	var progress := TowerProgress.new()
	progress.coins = 449
	check(not progress.buy_upgrade("range") and not progress.buy_unlock("ultimate"), "Range is locked to begin with")
	check(progress.buy_unlock("attack") and progress.coins == 399 and progress.is_open("range") and not progress.is_open("multishot"), "50 coins unlock it")
	check(not progress.buy_unlock("attack") and progress.next_unlock("attack") == "multishot", "and the next group waits for its own price")
	progress.coins = 1000
	check(progress.coins == 1000 and progress.buy_unlock("attack") and progress.coins == 600 and progress.next_unlock("attack") == "rapid", "Rapid fire comes after Multishot")
	progress.coins = 1500
	check(progress.buy_unlock("attack") and progress.coins == 0 and progress.is_open("rapid_chance") and progress.is_open("rapid_time") and progress.next_unlock("attack") == "bounce", "and 1,500 coins open both parts")
	progress.coins = 10000
	check(progress.buy_unlock("attack") and progress.coins == 0 and progress.is_open("bounce_range") and progress.next_unlock("attack") == "super", "then Bounce shot for 10,000")
	progress.coins = 100000000
	check(progress.buy_unlock("attack") and progress.coins == 0 and progress.is_open("super_chance") and progress.is_open("super_factor") and progress.next_unlock("attack") == "rend", "and Super criticals for 100M")
	progress.coins = 500000000000
	check(progress.buy_unlock("attack") and progress.coins == 0 and progress.is_open("rend_factor") and progress.next_unlock("attack") == "", "and Rend armour for 500B, the last on the tab")
	progress.coins = 600
	progress.stones = 40
	progress.stones = 100
	var offered := progress.offer_weapons().duplicate()
	check(offered.size() == 3 and progress.offer_weapons() == offered, "three ultimate weapons are on offer, and stay the same")
	var other: String = GameSettings.TOWER_ULTIMATES.keys().filter(func(id: String) -> bool: return not offered.has(id))[0]
	check(not progress.buy_weapon(other) and progress.buy_weapon(offered[0]) and progress.stones == 95, "the first costs 5 stones, from those three")
	check(progress.weapon_cost() == 50 and not progress.offer_weapons().has(offered[0]) and progress.offer_weapons().size() == 3, "the next costs 50, with new choices")
	progress.stones = 13355
	while progress.weapon_cost() >= 0 and progress.buy_weapon(progress.offer_weapons()[0]):
		pass
	check(progress.ultimates.size() == 10 and progress.stones == 5 and progress.offer_weapons().is_empty(), "all ten cost 13,355 stones")
	progress.stones = 10
	check(progress.buy_part("aegis", "block") and progress.stones == 0 and progress.ultimates["aegis"]["block"] == 1 and not progress.buy_part("aegis", "cooldown"), "and more stones upgrade them")
	# Ciaran's Workshop screenshot: 31.0% costs 30, 1.0% costs 30, 5 minutes costs 20.
	check(is_equal_approx(GameSettings.tower_ultimate_value("aegis", "block", 2), 0.31) and GameSettings.tower_ultimate_cost("aegis", "block", 2) == 30 and GameSettings.tower_ultimate_cost("aegis", "amplify", 0) == 30 and GameSettings.tower_ultimate_cost("aegis", "cooldown", 0) == 20, "the Aegis matches the screenshot")
	for row in [["arc", 2, 7961, 1, 5, 0.05, 0.275], ["seekers", 10, 3021, 5, 20, 180, 20], ["reaper", 2, 9119, 1, 5, 300, 50], ["slowfield", 5, 40, 0.2, 0.75, 180, 60], ["mines", 10, 3021, 3, 6, 200, 50],
			["goldrush", 5, 21, 15, 53, 300, 100], ["mire", 10, 3021, 30, 100, 125, 50], ["well", 30, 70, 15, 38, 200, 50], ["lights", 8, 43, 30, 90, 1, 4], ["aegis", 0.25, 0.8, 0.01, 0.2, 300, 50]]:
		var parts: Array = GameSettings.TOWER_ULTIMATES[row[0]]["parts"].keys()
		var right := parts.size() == 3
		for i in 3:
			right = right and is_equal_approx(GameSettings.tower_ultimate_value(row[0], parts[i], 0), row[1 + i * 2]) and is_equal_approx(GameSettings.tower_ultimate_value(row[0], parts[i], GameSettings.tower_ultimate_max(row[0], parts[i])), row[2 + i * 2])
		check(right, "%s goes from the lowest to the highest values in the list" % GameSettings.TOWER_ULTIMATES[row[0]]["name"])

	var rules := quiet_rules()
	check(rules.cash == GameSettings.TOWER_START_CASH and rules.wave == 1 and rules.health == rules.value("health"), "a run starts on wave 1 with full health and some cash")
	var price := rules.cost("damage")
	var damage := rules.value("damage")
	check(rules.buy("damage") and rules.cash == GameSettings.TOWER_START_CASH - price, "buying an upgrade takes its price")
	check(rules.value("damage") > damage and rules.cost("damage") > price, "the upgrade gets better and the next one costs more")
	rules.cash = 0
	check(not rules.buy("damage") and rules.cash == 0, "you can't buy without enough cash")
	rules.cash = 1e6
	rules.health = 3
	var full := rules.value("health")
	rules.buy("health")
	check(is_equal_approx(rules.health, 3 + rules.value("health") - full), "a Health upgrade also adds that much health now")
	rules.bought["range"] = GameSettings.TOWER_UPGRADES["range"]["max"]
	check(rules.is_maxed("range") and not rules.buy("range"), "a maxed upgrade can't be bought")

	rules.workshop = {"damage": 3}
	rules.new_run()
	check(rules.level("damage") == 3 and rules.level("health") == 0, "a new run keeps Workshop levels and drops the run's own")
	check(rules.cost("damage") == GameSettings.tower_cash_cost("damage", 0), "Workshop levels don't make cash prices higher")

	var safe := true
	for id in GameSettings.TOWER_UPGRADES:
		var top := GameSettings.tower_value(id, GameSettings.TOWER_UPGRADES[id]["max"])
		if GameSettings.TOWER_UPGRADES[id]["format"] == "percent" and id != "recovery":
			safe = safe and top <= 1.0
	check(safe and GameSettings.tower_value("defence", GameSettings.TOWER_UPGRADES["defence"]["max"]) < 1.0, "no chance goes past 100%, and Defence can't block everything")
	check(GameSettings.tower_value_text("crit_chance", 0) == "1%" and GameSettings.tower_value_text("crit_factor", 0) == "×1.20" and GameSettings.tower_value_text("wave_cash", 1) == "$4", "values are written as %, × and $")


# --- Waves ---

func _wave_checks() -> void:
	var rules := TowerRules.new(2)
	rules.workshop = {"health": 200, "damage": 100}
	rules.new_run()
	var coins := rules.coins_earned
	var wave_length := GameSettings.TOWER_WAVE_TIME + GameSettings.TOWER_BREAK_TIME
	var events := run_for(rules, wave_length + 0.1)
	check(rules.wave == 2 and events.has(TowerRules.Event.WAVE_SURVIVED) and events.has(TowerRules.Event.WAVE_STARTED), "surviving wave 1 starts wave 2")
	check(rules.coins_earned >= coins + 1, "a survived wave pays coins")
	check(rules.kills > 0, "the tower shoots enemies by itself (%d beaten)" % rules.kills)
	check(GameSettings.tower_enemy_health(10) > GameSettings.tower_enemy_health(1) and GameSettings.tower_enemy_damage(10) > GameSettings.tower_enemy_damage(1) and GameSettings.tower_wave_enemies(10) > GameSettings.tower_wave_enemies(1), "later waves have more, tougher enemies")
	check(TowerRules.is_boss_wave(10) and not TowerRules.is_boss_wave(9), "every 10th wave has a boss")
	rules._begin_wave(10)
	events = run_for(rules, 0.1)
	check(events.has(TowerRules.Event.BOSS_ARRIVED) and rules.enemies.any(func(e: Dictionary) -> bool: return e["kind"] == "boss"), "the boss leads wave 10")
	# Ciaran's targets: wave, then Drifter health, damage and speed, Dart speed,
	# chances of Drifter, Dart, Brute and Spitter, and enemies in the wave.
	for row in [[50, 477.46, 81.33, 1.03, 2.16, 82, 8, 7, 3, 17], [114, 6190.0, 543.8, 1.08, 2.63, 74, 10, 10, 6, 22],
			[226, 84290.0, 3360.0, 1.17, 3.2, 69, 11, 13, 7, 26], [250, 142350.0, 4610.0, 1.21, 3.31, 67, 12, 14, 7, 28],
			[451, 2539500.0, 27620.0, 1.35, 4.33, 62, 13, 16, 9, 32],
			[502, 4563500.0, 39250.0, 1.37, 4.7, 62, 13, 16, 9, 32],
			[525, 5514500.0, 45030.0, 1.38, 4.73, 62, 13, 16, 9, 32]]:
		var number: int = row[0]
		var unit := GameSettings.TOWER_SPEED_UNIT
		var got := [GameSettings.tower_enemy_health(number), GameSettings.tower_enemy_damage(number),
			GameSettings.tower_enemy_speed("drifter", number) / unit, GameSettings.tower_enemy_speed("dart", number) / unit,
			GameSettings.tower_enemy_chance("drifter", number), GameSettings.tower_enemy_chance("dart", number),
			GameSettings.tower_enemy_chance("brute", number), GameSettings.tower_enemy_chance("spitter", number),
			GameSettings.tower_wave_enemies(number)]
		var matches := true
		for i in got.size():
			matches = matches and is_equal_approx(got[i], row[i + 1])
		check(matches, "wave %d matches its balance targets" % number)
	var rising := true
	for number in range(1, 700):
		rising = rising and GameSettings.tower_enemy_health(number + 1) > GameSettings.tower_enemy_health(number) \
			and GameSettings.tower_enemy_damage(number + 1) > GameSettings.tower_enemy_damage(number)
	check(is_equal_approx(GameSettings.tower_enemy_health(870), 1.7979e8) and is_equal_approx(GameSettings.tower_enemy_damage(870), 267440.0), "wave 870 matches the screenshot")
	check(rising, "health and damage rise every wave, past 525 too")
	check(GameSettings.tower_wave_enemies(1000) == 32 and is_equal_approx(GameSettings.tower_enemy_chance("drifter", 1000), 62), "the mix and number of enemies stay put after wave 525")
	var dart := GameSettings.tower_enemy_speed("dart", 625) / GameSettings.TOWER_SPEED_UNIT
	check(dart > 4.73 and dart < 5.5 and GameSettings.tower_enemy_speed("drifter", 625) > GameSettings.tower_enemy_speed("drifter", 525), "speeds keep rising gently after wave 525 (a Dart's is %.2f at 625)" % dart)
	_enemy_table_checks()

	rules = quiet_rules()
	rules.cash = 100
	rules.bought["interest"] = 10
	rules.wave_time = wave_length - 0.01
	rules.step(FRAME)
	check(is_equal_approx(rules.cash, 100 + 0.6), "a wave pays 0.6%% interest on 100 (%.1f)" % rules.cash)


## Ciaran's enemy table and spawn rules.
func _enemy_table_checks() -> void:
	for row in [["drifter", 1.0, 1.0, 1, 1.0], ["brute", 5.0, 0.6, 4, 3.0], ["spitter", 1.0, 1.2, 2, 1.5], ["bulwark", 0.6, 0.4, 3, 1.5],
			["boss", 20.0, 0.4, 5, 5.0], ["leech", 2.0, 0.4, 4, 3.0], ["lancer", 1.0, 0.4, 4, 3.0], ["splitter", 2.0, 0.6, 4, 3.0],
			["dart", 1.0, 2.1, 2, 1.5], ["gremlin", 20.0, 2.1, 4, 3.0], ["herald", 20.0, 0.2, 4, 3.0], ["dynamo", 20.0, 0.2, 4, 3.0]]:
		var info: Dictionary = GameSettings.TOWER_ENEMIES[row[0]]
		var pace := GameSettings.tower_enemy_speed(row[0], 1) / GameSettings.tower_enemy_speed("drifter", 1)
		check(info["health"] == row[1] and is_equal_approx(pace, row[2]) and info["coins"] == row[3] and info["cash"] == row[4], "a %s matches the enemy table" % info["name"])
	for number in [750, 2000]:
		check(is_equal_approx(GameSettings.tower_enemy_speed("dart", number) / GameSettings.tower_enemy_speed("drifter", number), 3.9), "a Dart is 3.9 times as fast as a Drifter on wave %d" % number)
	for row in [[499, 1, 0, 0], [500, 1, 1, 0], [502, 1, 1, 0], [525, 1, 1, 0], [1000, 1, 4, 0], [8000, 1, 100, 1], [17000, 1, 100, 100], [449, 2, 0, 0], [450, 2, 1, 0], [295, 6, 1, 0], [10038, 6, 100, 100]]:
		check(GameSettings.tower_elite_chance(GameSettings.TOWER_ELITES, row[0], row[1]) == row[2] and GameSettings.tower_elite_chance(GameSettings.TOWER_SECOND_ELITES, row[0], row[1]) == row[3],
			"wave %d on tier %d has a %d%% chance of an elite and %d%% of a second" % row)
	for number in [80, 500, 3000]:
		var total := 0.0
		for kind in GameSettings.TOWER_ENEMIES:
			if GameSettings.TOWER_ENEMIES[kind]["group"] == "normal":
				total += GameSettings.tower_enemy_chance(kind, number, 2)
		check(is_equal_approx(total, 100.0), "the normal enemies' chances add up to 100%% on wave %d" % number)

	var rules := quiet_rules()
	var elites := {}
	for i in 60:
		rules._begin_wave(17001)
		for kind in rules._to_spawn:
			if GameSettings.TOWER_ENEMIES[kind]["group"] == "elite":
				elites[kind] = elites.get(kind, 0) + 1
	check(elites.size() == 3 and elites["leech"] + elites["splitter"] + elites["lancer"] == 120 and elites.values().min() > 20, "two elites come every wave by 17,000, shared by the three kinds (%s)" % elites)
	var early := {}
	for i in 300:
		early[rules._pick_kind(1)] = true
	check(early.keys() == ["drifter"], "wave 1 only has Drifters")

	for tier in [1, 2, 4]:
		rules = quiet_rules()
		rules.tier = tier
		var waves: Array[int] = []
		var most := 0
		for number in range(80, 1000):
			rules._begin_wave(number)
			most = maxi(most, rules._to_spawn.count("bulwark"))
			if rules._to_spawn.has("bulwark"):
				waves.append(number)
		if tier == 1:
			check(waves.is_empty(), "no Bulwarks on tier 1")
			continue
		var shortest := 1000
		for i in range(1, waves.size()):
			shortest = mini(shortest, waves[i] - waves[i - 1])
		check(most == 1 and shortest == (10 if tier == 2 else 9), "on tier %d Bulwarks come one at a time, at least %d waves apart" % [tier, shortest])

	rules = quiet_rules()
	for i in 12:
		rules.spawn("leech")
	check(not rules._has_room("leech") and rules._has_room("lancer") and rules._has_room("drifter"), "8 of an elite kind fill its own limit only")
	for i in 120:
		rules.spawn("drifter")
	check(not rules._has_room("drifter") and rules._has_room("lancer") and rules._has_room("boss"), "120 normal enemies leave room for the others")

	check(not GameSettings.tower_is_fleet_wave(14900, 1) and GameSettings.tower_is_fleet_wave(15000, 1) and not GameSettings.tower_is_fleet_wave(15050, 1) and GameSettings.tower_is_fleet_wave(15100, 1) and GameSettings.tower_is_fleet_wave(13750, 6), "fleets come every 100 waves from 15,000, sooner on higher tiers")
	rules = quiet_rules()
	rules._begin_wave(15000)
	check(rules._to_spawn.filter(func(k: String) -> bool: return GameSettings.TOWER_ENEMIES[k]["group"] == "fleet").size() == 1 and rules._to_spawn.size() >= 32 + 10 + 1 + 1, "a fleet brings escorts")


# --- Fighting ---

func _elite_checks(middle: Vector2) -> void:
	var none: Array[TowerRules.Event] = []
	var rules := quiet_rules()
	rules.bought["defence"] = 99
	rules.bought["regen"] = 500
	var full := rules.value("health")
	var leech := rules.spawn("leech", middle + Vector2(110, 0))
	leech["health"] = 1e9
	leech["max_health"] = 1e9
	run_for(rules, 3.9)
	check(is_equal_approx(rules.health, full * 0.92), "a Leech drains 2%% of full health a second, whatever the Defence, and stops repairs (%.3f)" % (rules.health / full))
	rules.enemies.clear()
	run_for(rules, 2.0)
	check(rules.health > full * 0.93, "repairs start again once it's gone")

	rules = quiet_rules()
	var splitter := rules.spawn("splitter", middle + Vector2(100, 0))
	var basic: float = splitter["max_health"] / 2.0
	var healths: Array[float] = []
	var beaten := 0
	while not rules.enemies.is_empty() and beaten < 100:
		if healths.is_empty() or not is_equal_approx(healths.back(), rules.enemies[0]["max_health"] / basic):
			healths.append(rules.enemies[0]["max_health"] / basic)
		rules._damage_enemy(rules.enemies[0], 1e9, false, none)
		beaten += 1
	check(beaten == 31 and healths.size() == 5, "a Splitter breaks in two 4 times, 31 pieces in all (%d)" % beaten)
	var right := healths.size() == 5
	for i in healths.size():
		right = right and is_equal_approx(healths[i], [2.0, 1.0, 1 / 4.0, 1 / 9.0, 1 / 16.0][i])
	check(right, "its Shards have 1, 1/4, 1/9 and 1/16 of a Drifter's health (%s)" % str(healths))

	rules = quiet_rules()
	rules.bought["knockback"] = 100
	var lancer := rules.spawn("lancer", middle + Vector2(140, 0))
	lancer["health"] = 1e9
	lancer["hit_timer"] = 30.0
	var events := run_for(rules, 29.5)
	check(not events.has(TowerRules.Event.TOWER_HIT), "a Lancer charges up for 30 seconds")
	events = run_for(rules, 1.0)
	check(events.count(TowerRules.Event.TOWER_HIT) == 1 and is_equal_approx(lancer["pos"].distance_to(middle), 140.0), "then fires a beam, and can't be knocked back")
	rules._to_spawn.clear()
	check(is_equal_approx(lancer["damage"], rules.spawn("drifter")["damage"] * 2.0), "its beam hits twice as hard as a Drifter")

	rules = quiet_rules()
	rules.cards = {"death_ray": 7, "extra_orb": 7}
	check(not rules._is_simple(rules.spawn("leech")) and not rules._is_simple(rules.spawn("boss")) and rules._is_simple(rules.spawn("brute")), "elites and Overlords can't be destroyed by Extra orb or Death ray")


func _bulwark_checks(middle: Vector2) -> void:
	var none: Array[TowerRules.Event] = []
	var rules := quiet_rules()
	rules.tier = 2
	var bulwark := rules.spawn("bulwark", middle + Vector2(130, 0))
	var near := rules.spawn("drifter", middle + Vector2(130, 60))
	var far := rules.spawn("drifter", middle + Vector2(-130, 0))
	for enemy: Dictionary in [near, far]:
		enemy["health"] = 1000.0
		rules._damage_enemy(enemy, 100.0, false, none)
	check(is_equal_approx(near["health"], 940.0) and is_equal_approx(far["health"], 900.0), "enemies near a Bulwark take 40% less damage")
	check(not rules._is_simple(near) and rules._is_simple(far), "and can't be destroyed outright")
	rules.cards = {"nuke": 7}
	rules.use_card("nuke")
	check(rules.enemies.size() == 2 and rules.enemies.has(near), "a Nuke leaves them too")
	rules._damage_enemy(bulwark, 1e9, false, none)
	check(rules.enemies.size() == 1 and rules._is_simple(near), "beating the Bulwark ends its field")
	near["health"] = 10.0
	rules.spawn("bulwark", middle + Vector2(130, 0))
	rules._damage_enemy(near, 12.0, false, none)
	check(near["health"] > 0.0, "a hit just big enough to beat an enemy isn't enough in the field")


func _fleet_checks(middle: Vector2) -> void:
	var none: Array[TowerRules.Event] = []
	var rules := quiet_rules()
	var owned := {"aegis": {"block": 2, "amplify": 0, "cooldown": 0}}
	rules.ultimates = owned
	var before := rules.weapons.amount(rules, "aegis", "block")
	var gremlin := rules.spawn("gremlin", middle + Vector2(GameSettings.TOWER_RADIUS + 18, 0))
	gremlin["health"] = 1e9
	rules._step_enemies(FRAME, none)
	check(rules.weapons.amount(rules, "aegis", "block") < before and rules.health == rules.value("health"), "a Gremlin takes an ultimate weapon level and does no damage")
	for i in 3:
		gremlin["hit_timer"] = 0.0
		rules._step_enemies(FRAME, none)
	check(not rules.weapons.is_on(rules, "aegis") and owned["aegis"]["block"] == 2, "with no levels left the weapon is off, and the Workshop isn't touched")
	var again := quiet_rules()
	again.ultimates = owned
	again.load_run(str_to_var(var_to_str(rules.save_run())))
	check(not again.weapons.is_on(again, "aegis"), "a saved run remembers it")
	rules._damage_enemy(gremlin, 1e12, false, none)
	check(rules.weapons.is_on(rules, "aegis") and is_equal_approx(rules.weapons.amount(rules, "aegis", "block"), before), "the levels come back when it's beaten")

	rules = quiet_rules()
	var herald := rules.spawn("herald", middle + Vector2(130, 0))
	var helped := rules.spawn("brute", middle + Vector2(130, 50))
	var plain: float = helped["max_health"]
	for i in 10:
		herald["hit_timer"] = 0.0
		rules._step_enemies(0.0001, none)
	check(is_equal_approx(helped["max_health"], plain * pow(1.15, 8)) and not herald.has("pulses"), "a Herald makes enemies near it stronger, up to 8 times")

	rules = quiet_rules()
	rules.wave = 15000
	var dynamo := rules.spawn("dynamo", middle + Vector2(130, 0))
	var weak: float = dynamo["damage"]
	check(is_equal_approx(weak, GameSettings.tower_enemy_damage(1)), "a Dynamo starts with wave 1's damage")
	rules._step_enemies(FRAME, none)
	for i in 60:
		rules._step_spits(FRAME, none)
	check(is_equal_approx(rules._hit_strength(dynamo), weak * 1.4) and rules.spits.is_empty(), "each hit makes its next 1.4 times as strong")
	rules._damage_enemy(dynamo, 1e18, false, none)
	check(rules.spits.size() == 1, "it fires one last shot when beaten")

	rules = quiet_rules()
	rules.bought["thorns"] = 20
	var tough := rules.spawn("gremlin", middle + Vector2(GameSettings.TOWER_RADIUS + 18, 0))
	tough["max_health"] = 1000.0
	tough["health"] = 500.0
	rules._thorns(tough, none)
	check(is_equal_approx(tough["health"], 500.0 - 500.0 * 0.2 * 0.15), "Thorns do little to a fleet")


## Rules with one weapon at these levels, and no wave arriving.
func weapon_rules(id: String, levels := [0, 0, 0]) -> TowerRules:
	var rules := quiet_rules()
	var parts: Array = GameSettings.TOWER_ULTIMATES[id]["parts"].keys()
	rules.ultimates = {id: {parts[0]: levels[0], parts[1]: levels[1], parts[2]: levels[2]}}
	rules.workshop = {"range": 0}
	return rules


func _weapon_checks() -> void:
	var middle := GameSettings.TOWER_FIELD / 2.0
	var none: Array[TowerRules.Event] = []
	var tough := func(rules: TowerRules, kind: String, at: Vector2) -> Dictionary:
		var enemy := rules.spawn(kind, middle + at)
		enemy["max_health"] = 1e9
		enemy["health"] = 1e9
		enemy["speed"] = 0.0
		return enemy

	var rules := weapon_rules("arc", [3, 2, 15])
	var base := rules.value("damage") * (1.0 + rules.value("crit_factor") * rules.value("crit_chance"))
	check(is_equal_approx(rules.weapons.damage(rules, "arc"), 9.0 * base), "weapon damage follows the formula")
	var group: Array[Dictionary] = []
	for i in 5:
		group.append(tough.call(rules, "brute", Vector2(100, i * 20)))
	for i in 200:
		rules.weapons.bolt_hit(rules, group[0], none)
	var struck := group.filter(func(enemy: Dictionary) -> bool: return enemy["health"] < 1e9).size()
	check(struck == 3 and rules.weapons.just_arcs.size() > 90 and rules.weapons.just_arcs.size() < 240, "Storm arc strikes 3 enemies, about 27.5%% of the time (%d strikes from 200 bolts)" % rules.weapons.just_arcs.size())

	rules = weapon_rules("seekers", [0, 0, 16])
	rules.bought["damage"] = 0
	var target: Dictionary = tough.call(rules, "brute", Vector2(250, 0))
	run_for(rules, 19.5)
	check(rules.weapons.seekers.is_empty() and target["health"] == 1e9, "a weapon waits for its cooldown first")
	run_for(rules, 3.0)
	check(is_equal_approx(1e9 - target["health"], rules.weapons.damage(rules, "seekers") * 5) and is_equal_approx(rules.weapons.wait_left("seekers"), 17.5), "5 Seekers chase an enemy down, and the wait has started again (%.1f)" % rules.weapons.wait_left("seekers"))

	rules = weapon_rules("mines", [0, 3, 0])
	rules.weapons._fire(rules, "mines")
	target = tough.call(rules, "brute", rules.weapons.state["mines"][0] - middle)
	rules.weapons._step_mines(rules, none)
	check(rules.weapons.state["mines"].size() == 5 and target["health"] < 1e9, "one of 6 Spark mines blows up when touched")
	rules.cards = {"area_of_effect": 7}
	check(is_equal_approx(rules.weapons.damage(rules, "mines"), 12.5 * base), "Area of effect adds 25%")

	rules = weapon_rules("reaper", [5, 1, 0])
	rules.weapons._fire(rules, "reaper")
	target = tough.call(rules, "boss", Vector2(200, 0))
	var pool: float = rules.weapons.state["pool"]
	run_for(rules, 6.0)
	check(target.has("marked") and rules.weapons.state["pool"] == pool, "Reaper wave marks enemies first")
	run_for(rules, 6.0)
	check(rules.weapons.state["pool"] == 0.0 and is_equal_approx(roundf(1e9 - target["health"]), roundf(pool)), "then does exactly the damage it holds")

	rules = weapon_rules("slowfield", [0, 11, 0])
	rules.weapons._fire(rules, "slowfield")
	check(is_equal_approx(rules.weapons.pace(rules, tough.call(rules, "boss", Vector2(100, 0))), 0.25) and is_equal_approx(rules.weapons.pace(rules, tough.call(rules, "gremlin", Vector2(100, 0))), 0.625) and rules.weapons.pace(rules, tough.call(rules, "brute", Vector2(300, 0))) == 1.0, "Time field slows enemies in range by 75%, and fleets half as much")

	rules = weapon_rules("goldrush")
	var plain := rules.spawn("brute", middle + Vector2(100, 0))
	rules._damage_enemy(plain, 1e9, false, none)
	var paid: Dictionary = rules.just_killed.back()
	rules.weapons._fire(rules, "goldrush")
	rules._damage_enemy(rules.spawn("brute", middle + Vector2(100, 0)), 1e9, false, none)
	check(is_equal_approx(rules.just_killed.back()["coins"], paid["coins"] * 5.0) and is_equal_approx(rules.just_killed.back()["cash"], paid["cash"] * 5.0), "Gold rush pays 5 times the cash and coins")

	rules = weapon_rules("mire")
	rules.weapons._fire(rules, "mire")
	target = tough.call(rules, "brute", Vector2(100, 0))
	for i in 180:
		rules.weapons._step_mire(rules, FRAME, none)
	check(is_equal_approx(roundf(1e9 - target["health"]), roundf(rules.weapons.damage(rules, "mire") * 3)), "Mire hurts what's in it once a second")

	rules = weapon_rules("well", [0, 0, 0])
	target = rules.spawn("drifter", middle + Vector2(130, 30))
	target["health"] = 1e9
	var big: Dictionary = tough.call(rules, "boss", Vector2(130, -30))
	rules.weapons._fire(rules, "well")
	run_for(rules, 3.0)
	check(target["pos"].distance_to(rules.weapons.state["well"]) < 1.0 and big["pos"].distance_to(middle) > 130.0 and rules.health == rules.value("health"), "Gravity well holds ordinary enemies, but not an Overlord")

	rules = weapon_rules("lights", [25, 60, 3])
	target = tough.call(rules, "brute", Vector2(100, 0))
	check(is_equal_approx(rules.weapons.light(rules, target), 43.0) and rules.weapons.light_angles(rules).size() == 4, "Searchlights multiply damage by up to 43")
	rules = weapon_rules("lights")
	target = tough.call(rules, "brute", Vector2(-100, 0))
	check(rules.weapons.light(rules, target) == 1.0, "but not outside their light")

	rules = weapon_rules("aegis", [0, 19, 25])
	run_for(rules, 101.0)
	check(rules.weapons.state["charges"] == 2 and is_equal_approx(rules.weapons.shielded(rules, 100.0), 100.0 * 0.75 * 0.8 * 0.8), "the Aegis gets stronger with each cooldown")
	rules.health = rules.value("health")
	rules._hurt_tower(1.0, none)
	check(rules.weapons.state["charges"] == 0 and is_equal_approx(rules.weapons.shielded(rules, 100.0), 75.0), "until a hit does damage")

	rules = weapon_rules("aegis")
	check(rules.weapons.toggle(rules, "aegis") and not rules.weapons.is_on(rules, "aegis") and rules.weapons.shielded(rules, 100.0) == 100.0, "a weapon can be switched off")
	for i in 39:
		rules.weapons.toggle(rules, "aegis")
	check(not rules.weapons.toggle(rules, "aegis") and rules.weapons.is_on(rules, "aegis"), "up to 40 switches a run")

	# Everything at once, then saved and carried on.
	rules = quiet_rules()
	for id: String in GameSettings.TOWER_ULTIMATES:
		rules.ultimates[id] = {}
		for part: String in GameSettings.TOWER_ULTIMATES[id]["parts"]:
			rules.ultimates[id][part] = GameSettings.tower_ultimate_max(id, part)
	rules.guard_time = 1e6
	rules._begin_wave(40)
	run_for(rules, 90.0)
	check(rules.kills > 40, "all ten weapons work together (%d beaten)" % rules.kills)
	rules.weapons.toggle(rules, "mire")
	var saved: Dictionary = str_to_var(var_to_str(rules.save_run()))
	var again := quiet_rules()
	again.ultimates = rules.ultimates
	again.load_run(saved)
	check(TowerRules.is_good_save(saved) and JSON.stringify(again.weapons.state) == JSON.stringify(rules.weapons.state), "a saved run remembers its weapons")
	saved["weapons"] = {"waits": {"nothing": 3, "arc": "x"}, "off": 5, "mines": ["x"]}
	again.load_run(saved)
	run_for(again, 1.0)
	saved.erase("weapons")
	again.load_run(saved)
	check(again.weapons.state["mines"].is_empty() and again.weapons.state["toggles"] == 0, "damaged or missing weapon details are left out")

	var prefs: Node = root.get_node("Prefs")
	prefs.set_values({GameSettings.TOWER_ULTIMATES_KEY: {"aegis": {"block": 3, "amplify": 1, "cooldown": 20}}})
	var progress := TowerProgress.new(prefs)
	check(GameSettings.tower_ultimate_value("aegis", "block", progress.ultimates["aegis"]["block"]) >= 0.37 - 0.0001 and progress.ultimates["aegis"]["cooldown"] == 20 and progress.weapon_cost() == 50, "an older Aegis is kept, no weaker, and counts as the first weapon")
	var choices := progress.offer_weapons().duplicate()
	var level: int = progress.ultimates["aegis"]["block"]
	progress = TowerProgress.new(prefs)
	check(progress.offer_weapons() == choices and progress.ultimates["aegis"]["block"] == level, "the choices are saved")
	prefs.set_values({GameSettings.TOWER_ULTIMATES_KEY: {}})


func _module_checks() -> void:
	# The tables.
	var shards := 0
	var coins := 0.0
	var totals := {}
	for level in range(1, 301):
		var cost := GameSettings.tower_module_cost(level)
		shards += cost[0]
		coins += cost[1]
		totals[level] = [shards, coins]
	# The site adds up from level 1, so without the first 7 shards and 10,000 coins.
	check(totals[50][0] - 7 == 2788 and is_equal_approx(totals[50][1] - 1e4, 16.44e6) and totals[100][0] - 7 == 22588 and is_equal_approx(totals[100][1] - 1e4, 8.29644e9) and totals[300][0] - 7 == 3136088, "slot levels cost what we looked up (%s)" % [[totals[50], totals[100], totals[300]]])
	check(absf(GameSettings.tower_module_main("cannon", 9, 200) / 16.24 - 1.0) < 0.02 and absf(GameSettings.tower_module_main("core", 9, 200) / 21.05 - 1.0) < 0.03 and absf(GameSettings.tower_module_main("generator", 9, 200) / 2.07 - 1.0) < 0.02 and is_equal_approx(GameSettings.tower_module_main("core", 9, 80), 3.05), "main effects match the ones we looked up")
	check(is_equal_approx(GameSettings.tower_module_main("cannon", 1, 300), GameSettings.tower_module_main("cannon", 1, 30)), "a rarity stops at its top level")
	for kind: String in TowerModules.KINDS:
		for rarity: String in GameSettings.TOWER_MODULE_CHANCES:
			check(GameSettings.TOWER_MODULES.values().any(func(info: Dictionary) -> bool: return info["kind"] == kind and info["rarity"] == rarity), "there are %s %s modules" % [rarity, kind])

	# Opening and drawing.
	var progress := TowerProgress.new()
	progress.gems = 100000
	progress.reach_wave(2, 89)
	check(not progress.modules.opened and progress.draw_modules(1).is_empty(), "no modules before wave 90 on tier 2")
	progress.reach_wave(2, 90)
	var modules := progress.modules
	check(modules.opened and modules.tickets == 10 and GameSettings.tower_reward_text(GameSettings.tower_milestone_reward(GameSettings.TOWER_MILESTONES[8], "free", 2), 2) == "Opens Modules", "then they open, with 10 tickets")
	var epic_in_ten := 0
	var rare_in_ten := 0
	var counts := {0: 0, 1: 0, 3: 0}
	for i in 60:
		var fresh := TowerModules.new()
		fresh.rng.seed = i
		fresh.tickets = 10
		var found := fresh.draw(10)
		epic_in_ten += int(found.any(func(item: Dictionary) -> bool: return item["rarity"] == 3))
	check(epic_in_ten == 60, "the first 10 draws always have an epic")
	modules.rng.seed = 4
	modules.draws = 500
	var longest := 0
	var gap := 0
	for i in 600:
		modules.items.clear()
		var found := modules.draw(10)
		rare_in_ten += int(found.any(func(item: Dictionary) -> bool: return item["rarity"] == 1))
		for item in found:
			counts[item["rarity"]] += 1
			gap = 0 if item["rarity"] == 3 else gap + 1
			longest = maxi(longest, gap)
	check(rare_in_ten == 600 and longest < 150, "every 10 draws have a rare, and an epic is never more than 150 away (longest wait %d)" % longest)
	check(absf(counts[0] / 60.0 - 68.5) < 2.5 and absf(counts[3] / 60.0 - 2.5) < 1.2, "common, rare and epic come about as often as they should (%s)" % counts)
	modules.items.clear()
	modules.tickets = 4
	progress.gems = 120
	check(modules.draw_cost(10) == 120 and progress.draw_modules(10).size() == 10 and modules.tickets == 0 and progress.gems == 0, "tickets go before gems")
	check(progress.draw_modules(1).is_empty(), "and no gems means no draw")

	# Slots.
	modules.items.clear()
	var gun := modules.add("trophy_hunter")
	check(gun["rarity"] == 3 and gun["subs"].size() == 2 and modules.add("iron_sight")["subs"].size() == 1, "an epic starts with 2 sub-effects, a common with 1")
	check(modules.equip(gun["uid"]) == "" and modules.equipped["cannon"] == gun["uid"], "a module goes in the slot of its kind")
	modules.shards["cannon"] = 100000
	progress.coins = int(1e15)
	check(progress.level_slot("cannon") and modules.shards["cannon"] == 99993 and progress.coins == int(1e15) - 10000, "level 1 takes 7 shards and 10,000 coins")
	check(progress.level_slot_far("cannon") == 40 and modules.levels["cannon"] == 41 and gun["subs"].size() == 3, "going on to level 41 opens its third sub-effect")
	progress.level_slot_far("cannon")
	check(modules.levels["cannon"] == 101 and modules.level_of(gun) == 60 and gun["subs"].size() == 3, "an epic counts only 60 levels of a level 101 slot")
	progress.restore_slot("cannon")
	check(modules.levels["cannon"] == 0 and modules.shards["cannon"] == 100000 and progress.coins == int(1e15) and gun["subs"].size() == 3, "restoring gives every shard and coin back, and keeps the sub-effects")
	progress.labs["module_shards"] = 30
	progress.labs["module_coins"] = 30
	check(modules.level_cost("cannon") == [5, 7000.0], "research makes levels cheaper")
	modules.levels["cannon"] = 299
	check(modules.level_cost("cannon")[1] <= GameSettings.TOWER_LEVEL_COINS, "even the last level can be paid for")
	modules.levels["cannon"] = 0

	# Rerolls.
	modules.rerolls = 100000
	gun["locks"] = [0]
	var kept_sub: Array = gun["subs"][0].duplicate()
	var good := true
	progress.labs["ban_cannon"] = 1
	check(modules.toggle_ban("cannon", "range") and not modules.toggle_ban("cannon", "multishot"), "one level of research bans one effect")
	for i in 200:
		modules.reroll(gun)
		var ids: Array = gun["subs"].map(func(sub: Array) -> String: return sub[0])
		good = good and gun["subs"][0] == kept_sub and ids.count(ids[1]) == 1 and ids.count(ids[2]) == 1 and not ids.slice(1).has("range")
		good = good and gun["subs"].all(func(sub: Array) -> bool: return sub[1] <= 2 and GameSettings.TOWER_MODULE_EFFECTS["cannon"][sub[0]]["values"][sub[1]] != 0)
	check(good and modules.rerolls == 100000 - 200 * 40, "rerolls keep locked ones, never repeat, never pass the module's rarity, and cost 40 with a lock")
	gun["locks"] = [0, 1, 2]
	check(not modules.can_reroll(gun), "with everything locked there's nothing to reroll")

	# Merging, all the way up.
	modules.items.clear()
	modules.equipped["cannon"] = 0
	modules.sets[0] = {}
	var main := modules.add("feather_shot")
	var steps := [["feather_shot", 3, 1], ["twin_barrel", 4, 2], ["feather_shot", 4, 1], ["twin_barrel", 6, 1], ["long_lens", 6, 1], ["feather_shot", 4, 2], ["feather_shot", 4, 1], ["feather_shot", 4, 1], ["feather_shot", 4, 1], ["feather_shot", 4, 1], ["feather_shot", 4, 1]]
	good = true
	for step: Array in steps:
		good = good and not modules.merge(main)
		for i in step[2]:
			modules.add(step[0], step[1])
		good = good and modules.merge(main)
	check(good and main["rarity"] == 14 and modules.items.size() == 1 and not modules.can_merge(main), "an epic merges from Epic to 5 stars, using up exactly what the recipes say")
	check(is_equal_approx(modules.unique_value(main), 40.0), "and its unique effect grows to the Ancestral one")
	var rare := modules.add("twin_barrel", 6)
	check(modules.recipe(rare).is_empty() and modules.unique_text(rare) == "", "a rare stops at Legendary+, with no unique effect")
	var favourite := modules.add("long_lens")
	var spare := [modules.add("long_lens"), modules.add("long_lens")]
	spare[0]["kept"] = true
	check(not modules.can_merge(favourite), "favourites aren't used up")
	modules.equip(spare[1]["uid"])
	spare[0]["kept"] = false
	check(not modules.can_merge(favourite) and modules.shatter(spare[1]) == 0, "nor is one in use, which can't be shattered either")

	# Shattering and undoing.
	modules.shards["cannon"] = 0
	var single := modules.add("feather_shot")
	var other_epic := modules.add("grim_notice")
	check(modules.shatter_value(single) == 1000 and modules.shatter_value(other_epic) == 0 and modules.shatter_value(modules.add("long_lens")) == 10 and modules.shatter_value(modules.add("long_lens", 2)) == 30 and modules.shatter_value(modules.add("long_lens", 3)) == 90 and modules.shatter_value(modules.add("iron_sight")) == 5, "shattering pays what Ciaran's rules say")
	progress.labs["shatter"] = 5
	check(modules.shatter(single) == 2000 and modules.shards["cannon"] == 2000, "and twice that with all the research")
	progress.labs["shatter"] = 0
	progress.gems = 20
	var undo := modules.add("twin_barrel", 5)
	check(not progress.unmerge(undo), "undoing a merge needs research")
	progress.labs["unmerge"] = 1
	check(progress.unmerge(undo) and undo["rarity"] == 4 and modules.shards["cannon"] == 2360 and progress.gems == 0, "then 20 gems turn a Legendary back into an Epic+ and 360 shards")
	check(not modules.can_unmerge(other_epic) and modules.can_unmerge(modules.add("long_lens", 3)), "a natural epic can't be undone")

	# Drops.
	var dropped := TowerModules.new()
	dropped.rng.seed = 9
	check(dropped.drop(1, 10).is_empty(), "nothing drops before modules open")
	dropped.opened = true
	var last := -100
	var drops := 0
	good = true
	for wave in range(1, 6000):
		var left := dropped.drop(3, wave)
		if left.has("rerolls"):
			good = good and left["rerolls"] == 5 and wave - last > 5
			last = wave
			drops += 1
	check(good and absf(drops / 6000.0 - 0.0857) < 0.02, "Overlords drop 5 reroll shards on tier 3, never twice in 5 waves (%d)" % drops)

	# Assist slots.
	progress.stones = 1000
	modules.items.clear()
	for slot in TowerModules.slots():
		modules.equipped[slot] = 0
	check(not progress.buy_assist("cannon", "open"), "assist slots are shut before tier 19")
	progress.bests[18] = 40
	var first := modules.add("trophy_hunter", 9)
	var second := modules.add("grim_notice", 9)
	check(modules.equip(second["uid"], "cannon_assist") != "" and progress.buy_assist("cannon", "open") and progress.stones == 0, "1,000 stones open one")
	modules.levels["cannon"] = 200
	modules.levels["cannon_assist"] = 200
	modules.equip(first["uid"])
	check(modules.equip(modules.add("trophy_hunter")["uid"], "cannon_assist") != "" and modules.equip(second["uid"], "cannon_assist") == "", "two modules with the same name can't share a kind")
	second["subs"] = [["multishot_targets", 5], ["damage_metre", 5]]
	first["subs"] = []
	modules.assists["cannon"]["sub"] = 24
	var gear := modules.effects()
	var alone := GameSettings.tower_module_main("cannon", 9, 200)
	check(is_equal_approx(gear["times"]["damage"], alone * (1.0 + (alone - 1.0) * 0.01)) and gear["special"]["grim_notice"] == 5.0 and gear["special"]["trophy_hunter"] == 26.0, "it starts at 1% of the main effect and an Epic unique effect")
	check(gear["plus"]["multishot_targets"] == 0.0 and is_equal_approx(gear["plus"]["damage_metre"], 0.15 * 0.24), "whole things are rounded down, the rest is a share")
	modules.assists["cannon"]["sub"] = 25
	check(modules.effects()["plus"]["multishot_targets"] == 1.0, "25% of 4 targets is one")
	progress.stones = 15 + 18
	check(progress.buy_assist("cannon", "main") and progress.buy_assist("cannon", "main") and progress.stones == 0 and is_equal_approx(modules.assist_share("cannon", "main"), 0.03), "each percent costs 3 stones more than the last")

	# Saving.
	modules.set_now = 1
	var again := TowerModules.new()
	again.load_from(str_to_var(var_to_str(modules.save())))
	check(JSON.stringify(again.save()) == JSON.stringify(modules.save()), "modules come back from a save just as they were")
	var broken := TowerModules.new()
	broken.load_from({"items": [{"uid": 1, "id": "nonsense", "rarity": 2}, {"uid": 2, "id": "tin_plate", "rarity": 99, "subs": ["x", ["nope", 1]]}, 7], "levels": {"cannon": 9999}, "equipped": {"cannon": 2}, "sets": 3, "bans": [], "assists": {"core": {"open": 5}}})
	check(broken.items.size() == 1 and broken.items[0]["rarity"] == 0 and broken.levels["cannon"] == 300 and broken.equipped["cannon"] == 0 and broken.assists["core"]["open"] == 1, "a damaged save can't break them")


## What the equipped modules do in a run.
func _module_run_checks() -> void:
	var none: Array[TowerRules.Event] = []
	var rules := quiet_rules()
	var plain := {}
	for id: String in GameSettings.TOWER_UPGRADES:
		plain[id] = rules.value(id)
	var rate := rules.coin_rate()
	rules.gear = {"times": {"damage": 3.0, "coins": 1.5, "ultimate": 4.0}, "plus": {"crit_chance": 0.1, "defence": 2.0}, "weapons": {"mines/cooldown": -500.0, "arc/damage": 8.0}, "special": {}}
	rules.ultimates = {"mines": {"damage": 0, "quantity": 0, "cooldown": 0}, "arc": {"damage": 0, "quantity": 0, "chance": 0}}
	check(is_equal_approx(rules.value("damage"), plain["damage"] * 3.0) and is_equal_approx(rules.value("crit_chance"), plain["crit_chance"] + 0.1) and is_equal_approx(rules.coin_rate(), rate * 1.5), "modules change damage, chances and coins")
	check(rules.value("defence") == 0.98 and rules.weapons.amount(rules, "mines", "cooldown") == 37.0, "Defence stops at 98%, and Spark mines wait at least 37 seconds")
	check(is_equal_approx(rules.weapons.damage(rules, "arc"), (GameSettings.tower_ultimate_value("arc", "damage", 0) + 8.0) * rules.value("damage") * 4.0 * (1.0 + rules.value("crit_factor") * rules.value("crit_chance"))), "a Core multiplies ultimate weapon damage")

	rules = quiet_rules()
	rules.wave = 50
	rules.gear["special"] = {"grim_notice": 100.0, "slow_leak": 100.0, "feather_shot": 40.0, "trophy_hunter": 26.0}
	var tough := rules.spawn("brute", rules.centre() + Vector2(60, 0))
	check(tough.has("doomed") and not rules.spawn("boss").has("doomed"), "Grim notice marks ordinary enemies")
	rules.bolts.append({"pos": tough["pos"], "target": tough, "damage": 0.001, "critical": false})
	rules._step_bolts(FRAME, none)
	check(tough["health"] <= 0.0, "and the first bolt destroys one")
	rules.gear["special"].erase("grim_notice")
	rules.enemies.clear()
	var leaky := rules.spawn("brute", rules.centre() + Vector2(60, 0))
	var full: float = leaky["max_health"]
	rules._bolt_modules(leaky)
	check(is_equal_approx(leaky["max_health"] / full, GameSettings.tower_enemy_health(49) / GameSettings.tower_enemy_health(50)), "Slow leak makes one as weak as a wave ago")
	var before := rules.strength()
	rules._destroy(rules.spawn("lancer"), none)
	check(rules.trophy_time == 26.0 and is_equal_approx(rules.strength(), before * 5.0), "Trophy hunter: 5 times the damage after an elite")

	rules = quiet_rules()
	rules.gear["special"] = {"moonlets": 4.0, "leaden_orbit": 2.5}
	rules.gear["plus"] = {"orbs": 2.0, "orb_speed": 1.0}
	check(rules.moonlet_positions().size() == 4 and rules.orb_positions().size() == 2, "Armour adds moonlets and orbs")
	var overlord := rules.spawn("boss", rules.orb_positions()[0])
	var hit: float = overlord["damage"]
	for i in 3:
		rules._orb_touch(overlord, none)
	check(is_equal_approx(overlord["damage"], hit * 0.975), "Leaden orbit weighs down what an orb can't destroy, with a rest between touches")
	rules.run_time = 100.0
	for i in 60:
		rules.run_time += 1.0
		rules._orb_touch(overlord, none)
	check(is_equal_approx(overlord["damage"], hit * 0.5), "up to half")
	rules.enemies.clear()
	overlord = rules.spawn("boss", rules.moonlet_positions()[0])
	full = overlord["health"]
	rules._step_orb(0.0001, none)
	check(is_equal_approx(overlord["health"], full * (1.0 - 0.15 / 4.0)), "a moonlet takes a quarter of 15% from an Overlord")
	rules.gear["special"] = {"standing_guard": 3.0}
	var places := rules.orb_positions()
	rules._step_orb(1.0, none)
	rules._step_small_orbs(FRAME, none)
	check(rules.orb_positions() == places and rules.small_orbs.size() == 6, "Standing guard: still orbs that fire 3 small ones each")

	rules = quiet_rules()
	rules.gear["special"] = {"skip_health": 1.0, "skip_attack": 1.0, "defy": 5.0, "deep_ledger": 100.0, "second_breath": 30.0, "quick_parcel": 20.0, "lucky_dip": 10.0, "kill_coins": 0.6}
	rules._begin_wave(2)
	check(is_equal_approx(rules.enemy_health(), GameSettings.tower_enemy_health(1)) and is_equal_approx(rules.enemy_damage(), GameSettings.tower_enemy_damage(1)), "enemies can skip a level")
	rules.cash = 12345.0
	check(is_equal_approx(rules.value("damage"), plain["damage"] * 5.0), "Deep ledger counts the digits in your cash")
	var survived := 0
	for i in 400:
		rules.health = 1.0
		rules._hurt_tower(1000.0, none)
		survived += int(rules.health > 0.0)
	check(absf(survived / 400.0 - 0.5) < 0.08, "Defy death never works more than half the time (%d of 400)" % survived)
	rules.breath_time = 40.0
	var fast := rules.haste()
	rules.breath_time = 5.0
	check(is_equal_approx(fast, 1.5) and is_equal_approx(rules.haste(), 1.25), "Second breath shoots 50% faster, then wears off")
	rules.weapons.state["waits"] = {"reaper": 50.0, "mire": 50.0, "arc": 5.0}
	rules.weapons.hurry(20.0)
	check(rules.weapons.state["waits"] == {"reaper": 30.0, "mire": 50.0, "arc": 0.0}, "Quick parcel shortens every wait but Mire's")
	rules.free_last_wave = 2
	rules.coins_earned = 0.0
	rules._destroy(rules.spawn("brute"), none)
	var dipped := rules.coins_earned
	rules.gear["special"] = {}
	rules.coins_earned = 0.0
	rules._destroy(rules.spawn("brute"), none)
	check(is_equal_approx(dipped / rules.coins_earned, 1.2 * (1.0 + 0.6 / rules.value("coin_bonus"))), "Lucky dip and Coins / kill add to what enemies drop")

	rules = quiet_rules()
	for id: String in GameSettings.TOWER_ULTIMATES:
		rules.ultimates[id] = {}
		for part: String in GameSettings.TOWER_ULTIMATES[id]["parts"]:
			rules.ultimates[id][part] = 0
	var waits: Array = TowerWeapons.FUSED.map(func(id: String) -> float: return rules.weapons.amount(rules, id, "cooldown"))
	rules.gear["special"] = {"three_as_one": -10.0, "watchful_eye": 15.0, "static_charge": 20.0, "swamp_fever": 100.0, "twin_wells": 90.0, "welcome_mat": 2.0}
	check(TowerWeapons.FUSED.all(func(id: String) -> bool: return is_equal_approx(rules.weapons.amount(rules, id, "cooldown"), (waits[0] + waits[1] + waits[2]) / 3.0 - 10.0)), "Three as one shares one wait")
	overlord = rules.spawn("boss", rules.centre() + Vector2(80, 0))
	overlord["held"] = 100.0
	overlord["health"] = 1e9
	full = overlord["health"]
	rules.weapons._welcome(rules, none)
	var once: float = overlord["health"]
	rules.weapons._welcome(rules, none)
	check(once < full and overlord["health"] == once, "Welcome mat greets an Overlord once")
	var friend := rules.spawn("brute", rules.centre() + Vector2(100, 0))
	check(rules.weapons.light_angles(rules)[0] == 0.0 and is_equal_approx(rules.weapons.light(rules, friend) / rules.weapons.light(rules, overlord), 15.0), "Watchful eye lights an Overlord, and what's near it takes 15 times the damage")
	rules.weapons.state["times"] = {"mire": 5.0, "well": 5.0}
	rules.weapons.state["well"] = rules.centre() + Vector2(80, 0)
	rules.weapons.state["well_two"] = rules.centre() - Vector2(80, 0)
	check(rules.weapons.misses(rules, friend) and rules.weapons.wells(rules).size() == 2 and is_equal_approx(rules.weapons.softened(rules, overlord), 0.1), "Swamp fever and Twin wells weaken what's in them")
	friend["shock"] = 20
	friend["health"] = 1e9
	rules._damage_enemy(friend, 100.0, false, none)
	check(is_equal_approx(1e9 - friend["health"], 200.0), "a full Static charge doubles damage")

	# Everything at once, for a while, then a save.
	rules.gear = TowerModules.no_effects()
	for id: String in GameSettings.TOWER_MODULES:
		if GameSettings.TOWER_MODULES[id].has("unique"):
			rules.gear["special"][id] = float(GameSettings.TOWER_MODULES[id]["unique"][0])
	rules.workshop = {"orbs": 1}
	rules.gear["plus"] = {"range": 40.0, "rapid_chance": 0.5, "rapid_time": 1.0, "damage_metre": 0.1, "multishot": 0.5, "multishot_targets": 2.0, "knockback": 0.3, "knockback_force": 1.0, "orbs": 1.0, "package_chance": 1.0}
	rules.unlocks = ["recovery"] as Array[String]
	rules.workshop = {"health": 2000, "damage": 60}
	rules.new_run()
	rules._begin_wave(120)
	run_for(rules, 90.0)
	check(rules.kills > 0 and rules.small_orb_wait > 0.0, "a run with every module goes on working (%d beaten)" % rules.kills)
	var saved: Dictionary = str_to_var(var_to_str(rules.save_run()))
	var later := TowerRules.new(2)
	later.gear = rules.gear
	check(TowerRules.is_good_save(saved), "and can be saved")
	later.load_run(saved)
	check(later.skipped_health == rules.skipped_health and later.breath_time == rules.breath_time and later.weapons.state["well_two"] == rules.weapons.state["well_two"], "and carries on")


func _orb_checks() -> void:
	var none: Array[TowerRules.Event] = []
	var rules := quiet_rules()
	var middle := rules.centre()
	var metre: float = GameSettings.TOWER_METRE
	check(rules.orbs().is_empty(), "no orbs to begin with")
	rules.workshop = {"orbs": 4, "orb_speed": 38}
	rules.perks.state["taken"] = {"orb": 2}
	rules.gear["plus"] = {"orbs": 4.0}
	rules.cards = {"extra_orb": 7}
	rules.labs = {"extra_orbs": 2, "orb_speed": 20}
	var ways := rules.orbs().map(func(orb: Dictionary) -> int: return orb["way"])
	check(ways.count(1) == 10 and ways.count(-1) == 3 and ways.size() == 13, "10 orbs clockwise and 3 the other way, at most")
	check(is_equal_approx(rules.value("orb_speed"), 8.1) and is_equal_approx(rules.extra_speed(), (8.1 + 5.1) * 0.9), "orbs turn 8.1 times a minute, and Extra orbs add the card and lose 10%")
	rules.gear = TowerModules.no_effects()
	rules.perks.state["taken"].clear()
	rules.cards = {"extra_orb": 1}
	rules.labs = {}
	rules.workshop = {"orbs": 1, "orb_speed": 4} # one turn a minute
	rules.enemies.clear()
	for i in 15 * 60:
		rules._step_orb(FRAME, none)
	var spots := rules.orbs()
	check(spots[0]["pos"].distance_to(middle + Vector2(0, 60.0 * metre)) < 1.0, "a quarter of a turn clockwise in 15 seconds, 60 m out")
	check(is_equal_approx(rules.extra_angle, -0.9 * TAU) and is_equal_approx(spots[1]["reach"], rules.value("range")), "and an Extra orb the other way, 3.6 times as fast, at the edge of Range")
	rules.gear["plus"] = {"range": 70.0 * metre}
	check(is_equal_approx(rules.orb_reach(), 80.0 * metre), "at 100 m of Range orbs are 80 m out")
	check(not rules.shift_orbs(1), "Extra orbs can't be moved without the research")
	rules.labs = {"extra_adjust": 1}
	for i in 20:
		rules.shift_orbs(1)
	check(is_equal_approx(rules.extra_reach(), 130.0 * metre) and rules.arena() * middle.y > 130.0 * metre, "with it, out to 1.3 times Range, and still in view")
	var kept := TowerRules.new(2)
	kept.gear = rules.gear
	kept.labs = rules.labs
	kept.load_run(str_to_var(var_to_str(rules.save_run())))
	check(is_equal_approx(kept.extra_reach(), 130.0 * metre), "a save remembers where")
	for i in 40:
		rules.shift_orbs(-1)
	check(is_equal_approx(rules.extra_reach(), 60.0 * metre), "and in to 60 m")
	rules.gear["plus"] = {}
	check(is_equal_approx(rules.extra_reach(), rules.value("range")), "or to the edge of a Range under 60 m")
	var boss := rules.spawn("boss", rules.orbs()[0]["pos"])
	check(not rules.can_shift_orbs() and not rules.shift_orbs(1), "not while an Overlord is alive")
	rules._step_orb(FRAME, none)
	check(boss["health"] == boss["max_health"], "orbs don't hurt Overlords without research")
	rules.labs = {"orb_boss": 10}
	for i in 5:
		rules._step_orb(FRAME, none)
	check(is_equal_approx(boss["health"], boss["max_health"] * 0.98), "with all of it, 2% as an orb arrives, not again as it passes")
	boss["orbs_on"] = []
	rules.spawn("bulwark", boss["pos"])
	rules._step_orb(FRAME, none)
	check(is_equal_approx(boss["health"], boss["max_health"] * 0.98) and rules.enemies.size() == 2, "and not in a Bulwark's field, nor the Bulwark")
	rules.enemies.clear()
	rules.spawn("brute", rules.orbs()[0]["pos"])
	rules._step_orb(FRAME, none)
	check(rules.enemies.is_empty(), "a Brute is destroyed at a touch")

	rules = quiet_rules()
	rules.workshop = {"shock_time": 40, "shock_size": 35}
	rules.gear["plus"] = {"shock_time": -8.0}
	rules.labs = {"shock_size": 20}
	check(is_equal_approx(rules.value("shock_time"), 7.0) and is_equal_approx(rules.value("shock_size"), 3.35), "shockwaves are never less than 7 seconds apart, and research adds 1 to their size")
	rules.lab_choice = {"shock_size": 5}
	check(is_equal_approx(rules.value("shock_size"), 2.6), "or less, if you choose a lower level")
	var shoved := []
	for entry: Array in [["drifter", 100.0], ["lancer", 100.0], ["boss", 100.0], ["drifter", 500.0]]:
		shoved.append(rules.spawn(entry[0], middle + Vector2(entry[1], 0)))
	rules._step_shock(6.9)
	check(is_equal_approx(shoved[0]["pos"].x - middle.x, 100.0), "nothing moves until it's time")
	rules._step_shock(0.2)
	var now := shoved.map(func(enemy: Dictionary) -> float: return snappedf(enemy["pos"].x - middle.x, 0.1))
	check(now == [170.0, 170.0, 100.0, 500.0], "then a shockwave moves everything in reach 15 m out, except Overlords (%s)" % [now])
	check(rules.shock_clock == 0.0, "and the wait starts again")
	rules.workshop = {}
	rules._step_shock(100.0)
	check(rules.shock_clock == 0.0, "there are none until they're unlocked")


func _perk_checks() -> void:
	var none: Array[TowerRules.Event] = []
	var rules := quiet_rules()
	var perks := rules.perks
	rules.wave = 5000
	perks.step(rules, none)
	check(perks.state["offer"].is_empty(), "no perks until they're researched")
	rules.labs = {"unlock_perks": 1}
	perks.refresh(rules)
	check([1, 20, 30, 40, 79].map(func(i: int) -> int: return perks.due_wave(rules, i)) == [200, 4000, 6500, 9500, 23150], "perks are due on the waves Ciaran gave")
	rules.labs.merge({"waves_required": 3, "perk_bonus": 8})
	perks.state["taken"] = {"perk_waves": 3}
	check(perks.due_wave(rules, 1) == 69 and perks.due_wave(rules, 5) == 345, "his example works out at 69 waves")
	rules.labs = {"unlock_perks": 1, "waves_required": 100, "perk_bonus": 25}
	check(perks.due_wave(rules, 1) == 25, "and 25 with everything")

	rules = quiet_rules()
	perks = rules.perks
	rules.labs = {"unlock_perks": 1, "perk_bonus": 25}
	var base := {}
	for id: String in GameSettings.TOWER_UPGRADES:
		base[id] = rules.value(id)
	var coins := rules.coin_rate()
	perks.state["taken"] = {"health": 5, "damage": 2, "defence": 5, "free": 1, "coins": 5, "speed": 1}
	perks.refresh(rules)
	check(is_equal_approx(rules.value("health"), base["health"] * 2.5) and is_equal_approx(rules.value("damage"), base["damage"] * 1.3 * 1.25), "multiplying perks are (1 + step x taken) x (1 + the bonus)")
	check(is_equal_approx(rules.value("defence"), base["defence"] + 0.25) and is_equal_approx(rules.value("free_utility"), base["free_utility"] + 0.0625) and is_equal_approx(rules.coin_rate(), coins * 1.75 * 1.25), "adding ones are step x taken x (1 + the bonus)")
	check(is_equal_approx(perks.extra_speed(rules), 1.25), "and the game can go up to ×6.25")

	# Trade-offs, with and without the research.
	rules.labs["improve_trades"] = 10
	var words := {"t_damage": "×1.65", "t_coins": "×1.98", "t_enemy_health": "55%", "t_enemy_damage": "55%", "t_speed": "44%", "t_cash": "×13.2", "t_regen": "×8.8", "t_boss": "73.5%", "t_steal": "×2.75"}
	check(words.keys().all(func(id: String) -> bool: return perks.text(rules, id, 1).contains(words[id])), "Improve trade-off perks gets to the numbers Ciaran gave")
	rules.labs = {"unlock_perks": 1}
	rules.tier = 1
	rules.wave = 100
	rules.perks.reset()
	var plain := {}
	for kind in ["boss", "spitter", "drifter"]:
		plain[kind] = rules.spawn(kind)
	perks.state["taken"] = {"t_damage": 1, "t_enemy_health": 1, "t_ranged": 1, "t_speed": 1, "t_boss": 1, "t_coins": 1, "t_cash": 1, "t_steal": 1}
	perks.refresh(rules)
	var changed := {}
	for kind in plain:
		changed[kind] = rules.spawn(kind)
	check(is_equal_approx(changed["boss"]["health"], plain["boss"]["health"] * 8.0 * 0.5 * 0.3) and is_equal_approx(changed["boss"]["speed"], plain["boss"]["speed"] * 0.6 * 1.5), "Overlords change with their perks")
	check(is_equal_approx(changed["spitter"]["damage"], plain["spitter"]["damage"] * 7.5) and changed["spitter"]["stop"] < plain["spitter"]["stop"] and is_equal_approx(changed["drifter"]["damage"], plain["drifter"]["damage"] * 2.5), "so do Spitters and the rest")
	rules._damage_enemy(changed["drifter"], 1e30, false, none)
	check(rules.just_killed.back()["cash"] == 0.0 and rules.just_killed.back()["coins"] > 0.0, "Cash for waves only takes the cash from enemies, not the coins")

	# Offers.
	rules = quiet_rules()
	perks = rules.perks
	rules.labs = {"unlock_perks": 1, "perk_options": 2, "first_perk": 2, "auto_perk": 1}
	rules.perk_plan = {"first": ["damage", "damage"], "banned": ["loan", "t_cash", "health"], "ranking": [], "auto": false}
	rules.wave = 400
	perks.refresh(rules)
	var events: Array[TowerRules.Event] = []
	perks.step(rules, events)
	var offer: Array = perks.state["offer"].duplicate()
	check(events == [TowerRules.Event.PERK] and offer.size() == 4 and offer[0] == "damage", "wave 200 brings an offer of 4, headed by the first choice")
	perks.step(rules, events)
	check(perks.state["offer"] == offer and not perks.take(rules, "health"), "it stays the same until one is taken")
	var saved: Dictionary = str_to_var(var_to_str(rules.save_run()))
	var again := quiet_rules()
	again.labs = rules.labs
	again.load_run(saved)
	check(again.perks.state["offer"] == offer, "even after saving")
	check(perks.take(rules, "damage") and perks.next_wave == 400, "taking one makes the next due")
	perks.step(rules, events)
	check(perks.state["offer"][0] == "damage", "and the second first choice comes with it")
	perks.take(rules, "damage")
	perks.step(rules, events)
	check(perks.state["offer"].is_empty() and rules.value("damage") > base["damage"] * 1.29, "then there's a wait")
	rules.ultimates = {"arc": {"damage": 0, "quantity": 0, "chance": 0}}
	var kinds := {"standard": 0, "weapon": 0, "trade": 0}
	var repeats := 0
	var banned := 0
	for i in 1500:
		perks.state["offer"] = []
		perks._make_offer(rules)
		kinds[GameSettings.TOWER_PERKS[perks.state["offer"][0]]["kind"]] += 1
		for id: String in perks.state["offer"]:
			repeats += int(perks.state["offer"].count(id) > 1)
			banned += int(rules.perk_plan["banned"].has(id) or (GameSettings.TOWER_PERKS[id].has("weapon") and id != "w_arc"))
	check(repeats == 0 and banned == 0, "offers have no repeats, banned perks or perks for weapons you don't own")
	check(absi(kinds["weapon"] - 300) < 60 and absi(kinds["trade"] - 180) < 50, "about 20%% are weapon perks and 12%% trade-offs (%s)" % kinds)
	rules.perk_plan = {"first": [], "banned": [], "ranking": ["w_arc", "regen"], "auto": true}
	perks.state["offer"] = ["health", "regen"]
	perks.step(rules, events)
	check(perks.count("regen") == 1, "Auto pick takes the highest in the ranking")
	perks.state["offer"] = ["health", "interest"]
	perks.step(rules, events)
	check(perks.count("health") == 1, "or the first when none are ranked")
	rules.wave = 100000
	run_for(rules, 3.0)
	check(perks.next_wave == -1 and perks.total() == 63, "every perk can be taken in the end (%d)" % perks.total())

	# Weapons.
	rules = weapon_rules("seekers")
	rules.labs = {"unlock_perks": 1}
	rules.perks.state["taken"] = {"w_seekers": 1}
	check(rules.weapons.amount(rules, "seekers", "quantity") == 9.0, "4 more Seekers makes 9")
	rules.perks.state["offer"] = ["loan"]
	rules.perks.state["lend"] = "goldrush"
	check(rules.perks.title("loan") == "Borrow Gold rush" and rules.perks.take(rules, "loan") and is_equal_approx(rules.weapons.amount(rules, "goldrush", "bonus"), 9.0), "Borrow a weapon says which, and lends it partly upgraded")
	saved = str_to_var(var_to_str(rules.save_run()))
	check(not rules.ultimates.has("goldrush") and rules.armoury().size() == 2, "without giving it for good")
	again = quiet_rules()
	again.ultimates = rules.ultimates
	again.load_run(saved)
	check(again.armoury().has("goldrush") and again.perks.count("w_seekers") == 1, "a saved run remembers its perks")
	saved["perks"] = {"taken": {"nothing": 1, "health": 99, "damage": "x"}, "offer": 3, "loan": 5}
	again.load_run(saved)
	check(again.perks.state["taken"] == {"health": 5} and again.perks.state["offer"].is_empty(), "damaged perks are left out")
	saved.erase("perks")
	again.load_run(saved)
	check(again.perks.total() == 0, "and older runs carry on without any")
	rules.new_run()
	check(rules.armoury().size() == 1 and rules.perks.total() == 0, "a new run starts without perks")
	rules.cards = {}
	rules.perks.state["taken"] = {"orb": 2}
	check(rules.orb_positions().size() == 2, "orb perks work without the card")

	# Choices made between runs.
	var progress := TowerProgress.new()
	progress.reach_wave(1, 100)
	progress.reach_wave(2, 149)
	check(not progress.research_open("unlock_perks") and not progress.research_open("perk_bonus"), "perk research waits for tier 2, wave 150")
	progress.reach_wave(2, 250)
	check(progress.research_open("unlock_perks") and not progress.research_open("perk_bonus") and not progress.research_open("first_perk"), "and the rest for Unlock perks")
	check(progress.research_cost("unlock_perks") == 1500000 and GameSettings.tower_time_text(progress.research_time("unlock_perks")) == "3d 11h", "Unlock perks costs what Ciaran gave")
	progress.labs["unlock_perks"] = 1
	check(progress.research_open("perk_bonus") and progress.research_open("waves_required") and progress.research_open("first_perk"), "which opens them")
	check(progress.plan_perk("banned", "health") != "", "banning needs its research")
	progress.labs.merge({"ban_perks": 2, "first_perk": 2, "perk_ranking": 3}, true)
	check(progress.plan_perk("banned", "health") == "" and progress.plan_perk("banned", "w_arc") != "" and progress.perk_plan["banned"] == ["health"], "you can't ban perks for weapons you don't own")
	check(progress.plan_perk("first", "damage") == "" and progress.plan_perk("first", "damage") == "" and progress.plan_perk("first", "t_cash") != "" and progress.perk_plan["first"] == ["damage", "damage"], "the first choice can be the same twice, but only a standard perk")
	progress.saved_run = {"enemies": []}
	check(progress.plan_perk("banned", "health") != "" and progress.perk_plan["banned"] == ["health"], "nothing changes during a run")


func _fight_checks() -> void:
	var middle := GameSettings.TOWER_FIELD / 2.0
	var rules := quiet_rules()
	var outside := true
	for i in 200:
		var pos: Vector2 = rules.spawn("drifter")["pos"]
		outside = outside and not Rect2(Vector2.ZERO, GameSettings.TOWER_FIELD).has_point(pos)
	check(outside, "enemies arrive from outside the play area")

	rules = quiet_rules()
	rules.spawn("drifter", middle + Vector2(rules.value("range") + 60, 0))
	run_for(rules, 0.2)
	check(rules.bolts.is_empty(), "the tower doesn't shoot past its range")
	rules.enemies[0]["pos"] = middle + Vector2(100, 0)
	var cash := rules.cash
	var events := run_for(rules, 3.0)
	check(events.has(TowerRules.Event.KILLED) and rules.enemies.is_empty() and rules.cash > cash, "an enemy in range is shot, and pays cash")

	rules = quiet_rules()
	rules.spawn("drifter", middle + Vector2(130, 0))
	var near := rules.spawn("drifter", middle + Vector2(-80, 0))
	rules.step(FRAME)
	check(rules.bolts.size() == 1 and is_same(rules.bolts[0]["target"], near), "it shoots the nearest enemy first")

	rules = quiet_rules()
	rules.bought["damage"] = 50
	for i in 4:
		rules.spawn("drifter", middle + Vector2(130, i * 10 - 20))
	rules.bought["multishot"] = 200 # 100%, past its real top
	rules.step(FRAME)
	check(rules.bolts.size() == 2, "a multishot fires at 2 enemies to begin with")
	var aimed := {}
	for bolt in rules.bolts:
		aimed[bolt["target"]["pos"]] = true
	check(aimed.size() == 2, "each multishot bolt has its own target")

	# Hits on the tower. Damage is set to nearly nothing so the enemy lives.
	rules = quiet_rules()
	var brute := rules.spawn("brute", middle + Vector2(GameSettings.TOWER_RADIUS + 16, 0))
	brute["health"] = 1e6
	brute["max_health"] = 1e6
	var before := rules.health
	events = Array(rules.step(FRAME))
	check(events.has(TowerRules.Event.TOWER_HIT) and rules.health < before, "an enemy touching the tower hurts it")
	events = run_for(rules, 0.9)
	check(not events.has(TowerRules.Event.TOWER_HIT), "it hits once a second, not every frame")

	rules.bought["defence"] = 100 # 50%, past its real top
	rules.bought["thorns"] = 20
	rules.bought["regen"] = 0
	brute["hit_timer"] = 0.0
	before = rules.health
	var blow := rules._hit_strength(brute)
	var brute_health: float = brute["health"]
	rules.bolts.clear()
	rules._step_enemies(FRAME, [] as Array[TowerRules.Event])
	check(is_equal_approx(before - rules.health, blow * 0.5), "50% Defence halves the hit")
	check(is_equal_approx(brute_health - brute["health"], brute["max_health"] * 0.2), "20% Thorns takes a fifth of the enemy's full health")

	rules = quiet_rules()
	var spitter := rules.spawn("spitter", middle + Vector2(125, 0))
	spitter["health"] = 1e6
	events = run_for(rules, 1.5)
	check(events.has(TowerRules.Event.TOWER_HIT) and spitter["pos"].distance_to(middle) > 100, "a Spitter stops and shoots from a distance")

	# Thorns reach enemies that hit from a distance, and Overlords for half.
	for row in [["spitter", 125, 0.2], ["lancer", 141, 0.2], ["leech", 111, 0.01], ["boss", GameSettings.TOWER_RADIUS + 30, 0.1]]:
		rules = quiet_rules()
		rules.bought["thorns"] = 20
		rules.labs = {"leech_thorns": 10} # 5% of Thorn damage, for a Leech
		var thorned := rules.spawn(row[0], middle + Vector2(row[1], 0))
		thorned["max_health"] = 1e9
		thorned["health"] = 1e9
		thorned["damage"] = 0.001
		var hits := 0
		for i in 2400: # a Lancer charges for 30 seconds
			hits += Array(rules.step(FRAME)).count(TowerRules.Event.TOWER_HIT)
			if hits > 0:
				break
		check(hits == 1 and absf(1e9 - thorned["health"] - 1e9 * row[2]) < 1e6, "20%% Thorns takes %d%% from a %s with each hit" % [row[2] * 100, row[0]])

	# A shot in the air still knows its Spitter after a save.
	rules = quiet_rules()
	rules.bought["thorns"] = 99
	var gone := rules.spawn("spitter", middle + Vector2(0, 120))
	var shooter := rules.spawn("spitter", middle + Vector2(120, 0))
	rules._step_enemies(FRAME, [] as Array[TowerRules.Event])
	rules._damage_enemy(gone, 1e9, false, [] as Array[TowerRules.Event])
	var resumed := quiet_rules()
	var shots: Dictionary = str_to_var(var_to_str(rules.save_run()))
	check(rules.spits.size() == 2 and TowerRules.is_good_save(shots), "a run with shots in the air can be saved")
	check(is_same(rules.spits[1]["from"], gone) or is_same(rules.spits[0]["from"], gone), "saving leaves the run itself alone")
	resumed.load_run(shots)
	var shooter_health: float = resumed.enemies[0]["health"]
	for i in 60:
		resumed._step_spits(FRAME, [] as Array[TowerRules.Event])
	check(resumed.enemies.size() == 1 and is_equal_approx(shooter_health - resumed.enemies[0]["health"], shooter["max_health"] * 0.99), "Thorns still find the Spitter after a save")
	shots["spits"][0]["from"] = 9
	shots["spits"][1]["from"] = 9
	check(not TowerRules.is_good_save(shots), "a save whose shot points at a missing enemy is refused")

	_elite_checks(middle)
	_bulwark_checks(middle)
	_fleet_checks(middle)

	rules = quiet_rules()
	rules.bought["knockback"] = 100
	rules.bought["knockback_force"] = 40
	var pushed := rules.spawn("drifter", middle + Vector2(80, 0))
	pushed["health"] = 1e6
	run_for(rules, 0.2)
	check(pushed["pos"].distance_to(middle) > 100, "knockback pushes an enemy away")
	rules = quiet_rules()
	rules.bought["knockback"] = 100
	var heavy := rules.spawn("boss", middle + Vector2(100, 0))
	heavy["speed"] = 0.0
	heavy["health"] = 1e6
	run_for(rules, 0.2)
	var push: float = heavy["pos"].distance_to(middle) - 100
	check(push > 0.0 and push < 10.0, "an Overlord is so heavy it barely moves (%.1f)" % push)

	# One hit that always pushes: 45 pixels x force / mass, away from the tower.
	var pushes: Array[float] = []
	for setup: Array in [[0, 1, 1.0], [40, 1, 1.0], [40, 1525, 1.0], [40, 1, 0.3]]:
		rules = quiet_rules()
		rules.workshop = {"knockback": 80, "knockback_force": setup[0]}
		rules.gear["plus"] = {"knockback": 1.0}
		if setup[2] < 1.0:
			rules.perks.state["taken"] = {"t_steal": 1}
			rules.perks.refresh(rules)
		rules.wave = setup[1]
		var hit := rules.spawn("drifter", middle + Vector2(60, 0))
		hit["speed"] = 0.0
		hit["health"] = 1e12
		hit["max_health"] = 1e12
		rules.bolts.assign([{"pos": hit["pos"], "from": rules.centre(), "target": hit, "strength": 1.0, "damage": 1.0, "critical": false, "super": false}])
		rules._step_bolts(0.0, [] as Array[TowerRules.Event])
		pushes.append(hit["pos"].x - middle.x - 60.0)
	check(is_equal_approx(pushes[0], 45.0 * 0.4 / 1.05) and is_equal_approx(pushes[1], 45.0 * 6.08 / 1.05), "Knockback force sets how far a hit pushes (%.1f, then %.1f)" % [pushes[0], pushes[1]])
	check(is_equal_approx(pushes[2], pushes[1] / 2.0) and is_equal_approx(pushes[3], pushes[1] * 0.3), "it's weaker on heavier enemies in late waves, and with the Life steal or Knockback perk")

	rules = quiet_rules()
	rules.health = 5
	run_for(rules, 5.0)
	check(is_equal_approx(rules.health, 5 + 5 * rules.value("regen")), "the tower repairs itself")
	run_for(rules, 18.0)
	rules.health = rules.value("health")
	rules.step(FRAME)
	check(rules.health <= rules.value("health"), "health never goes past full")

	rules = quiet_rules()
	rules.spawn("drifter", middle + Vector2(GameSettings.TOWER_RADIUS + 10, 0))
	rules.health = 0.5
	events = Array(rules.step(FRAME))
	check(events.has(TowerRules.Event.GAME_OVER) and rules.over and rules.health == 0.0, "the run ends when health reaches 0")
	check(rules.step(1.0).is_empty() and not rules.can_buy("damage"), "nothing more happens after that")


# --- Cards ---

func _card_checks() -> void:
	check(range(7).map(func(i: int) -> int: return GameSettings.tower_card_level([0, 1, 2, 3, 28, 79, 80][i])) == [0, 1, 1, 2, 5, 6, 7], "1, 3, 8, 16, 28, 48 and 80 copies make levels 1 to 7")
	check(GameSettings.TOWER_CARDS.values().all(func(card: Dictionary) -> bool: return card["values"].size() == 7), "every card has 7 levels")
	var progress := TowerProgress.new()
	check(not progress.toggle_card("keen_edge"), "a card you haven't found can't be equipped")
	var found := progress.add_card("keen_edge")
	check(found["new_level"] and found["level"] == 1 and progress.toggle_card("keen_edge"), "a found card can be equipped")
	progress.add_card("thick_walls")
	check(not progress.toggle_card("thick_walls") and progress.equipped.size() == 1, "only 1 fits in the first slot")
	progress.gems = 69
	check(progress.buy_card_slot() and progress.gems == 19 and progress.toggle_card("thick_walls"), "50 gems buy a second slot")
	check(progress.toggle_card("thick_walls") and progress.equipped.size() == 1, "pressing an equipped card takes it off")
	check(progress.buy_cards(1).is_empty() and progress.gems == 19, "19 gems don't buy a card")
	progress.gems = 200
	check(progress.buy_cards(10).size() == 10 and progress.gems == 0, "200 gems buy 10 cards")
	var chances := progress.card_chances()
	var total := 0.0
	for id: String in chances:
		total += chances[id]
	check(is_equal_approx(total, 100.0) and not chances.has("death_ray") and not chances.has("package_chance"), "the chances add up to 100%, without cards that aren't open yet")
	progress.reach_wave(1, 250)
	progress.unlocks.append("recovery")
	chances = progress.card_chances()
	check(chances.has("death_ray") and chances.has("package_chance"), "wave 250 opens Death ray, and Recovery its card")
	var counts := {"common": 0, "rare": 0, "epic": 0}
	for i in 4000:
		progress.copies.keys().map(func(id: String) -> void: progress.copies[id] = 1)
		counts[GameSettings.TOWER_CARDS[progress.find_card()["id"]]["rarity"]] += 1
	check(absi(counts["common"] - 3200) < 120 and absi(counts["rare"] - 680) < 110 and absi(counts["epic"] - 120) < 50, "about 80%% are common, 17%% rare and 3%% epic (%s)" % counts)
	for id: String in progress.copies:
		progress.copies[id] = 80 if id != "nuke" else 79
	progress.gems = 100
	check(progress.buy_cards(5).size() == 1 and progress.card_level("nuke") == 7 and progress.gems == 80, "finished cards are never drawn or paid for")
	progress.use_preset(1)
	check(progress.equipped.is_empty(), "another preset starts empty")
	progress.toggle_card("nuke")
	progress.use_preset(0)
	check(progress.equipped == ["keen_edge"] and progress.presets[1] == ["nuke"], "and each set keeps its own cards")

	var rules := quiet_rules()
	var damage := rules.value("damage")
	var critical := rules.value("crit_chance")
	rules.cards = {"keen_edge": 2, "weak_spots": 1}
	check(is_equal_approx(rules.value("damage"), damage * 2.0) and is_equal_approx(rules.value("crit_chance"), critical + 0.05), "cards change their upgrades")
	var highest: float = GameSettings.tower_value("crit_chance", GameSettings.TOWER_UPGRADES["crit_chance"]["max"]) + GameSettings.tower_card_value("weak_spots", 7)
	check(highest <= 1.0 and GameSettings.tower_card_value("cold_ring", 7) < 1.0, "top level cards stay within sensible limits")

	var middle := GameSettings.TOWER_FIELD / 2.0
	rules = quiet_rules()
	rules.cards = {"second_wind": 1}
	var enemy := rules.spawn("drifter", middle + Vector2(GameSettings.TOWER_RADIUS + 10, 0))
	enemy["health"] = 1e6
	rules.health = 0.1
	var events := Array(rules.step(FRAME))
	check(events.has(TowerRules.Event.SECOND_WIND) and not rules.over and rules.health > rules.value("health") * 0.49, "Second wind saves the tower and gives back half its health")
	rules._hurt_tower(1e9, [] as Array[TowerRules.Event])
	check(not rules.over and rules.health > 0.0, "and nothing hurts it for a while")
	run_for(rules, 10.5)
	rules._hurt_tower(1e9, [] as Array[TowerRules.Event])
	rules.step(FRAME)
	check(rules.over, "but only once a run")

	rules = quiet_rules()
	rules.cards = {"energy_shield": 1}
	rules.new_run()
	rules._to_spawn.clear()
	rules._hurt_tower(1e9, [] as Array[TowerRules.Event])
	check(rules.health == rules.value("health"), "Energy shield blocks a hit completely")
	rules._hurt_tower(1.0, [] as Array[TowerRules.Event])
	check(rules.health < rules.value("health"), "then has to recharge")

	rules = quiet_rules()
	rules.cards = {"nuke": 7, "demon_mode": 1}
	rules.new_run()
	rules._to_spawn.clear()
	for i in 5:
		rules.spawn("drifter", middle + Vector2(300, i * 20))
	rules.spawn("boss", middle + Vector2(300, 0))
	check(rules.use_card("nuke") and rules.enemies.size() == 1 and rules.enemies[0]["kind"] == "boss" and not rules.use_card("nuke"), "Nuke clears everything but the Overlord, once")
	rules._hurt_tower(1e9, [] as Array[TowerRules.Event])
	check(is_equal_approx(rules.guard_time, 15.0) and rules.health == rules.value("health"), "and nothing hurts the tower for 15 seconds after")
	var strong := rules.strength()
	check(rules.use_card("demon_mode") and is_equal_approx(rules.strength(), strong * 300.0) and not rules.use_card("demon_mode"), "Demon mode does 300 times the damage, once")
	rules._hurt_tower(1e9, [] as Array[TowerRules.Event])
	check(rules.health == rules.value("health"), "and the tower can't be hurt")

	rules = quiet_rules()
	rules.cards = {"extra_orb": 7}
	for i in 12:
		rules.spawn("drifter", middle + Vector2.from_angle(i * TAU / 12) * 200)["health"] = 1e9
	run_for(rules, 12.0)
	check(rules.kills > 0, "Extra orb destroys enemies it touches, however tough")

	rules = TowerRules.new(3)
	rules.cards = {"intro_sprint": 1}
	rules.best_wave = 500
	rules.workshop = {"health": 200, "damage": 100} # strong enough to get there
	rules.new_run()
	run_for(rules, 2.0 * rules.wave_length() + 1.0)
	check(rules.wave == 20 and rules.coins_earned == 0.0, "Intro sprint is at wave 20 after 2 waves, with no coins (%d)" % rules.wave)
	rules.cards["nuke"] = 1
	rules._begin_wave(11)
	check(rules._to_spawn[0] == "boss" and not rules.can_use("nuke"), "each sprint wave has an Overlord, and Nuke has to wait")
	rules.best_wave = 15
	check(rules._next_wave([] as Array[TowerRules.Event]) == 15, "and it stops at your best wave")

	rules = quiet_rules()
	rules.cards = {"super_tower": 1}
	rules.new_run()
	rules._to_spawn.clear()
	rules.guard_time = 1e6
	var resting := not rules.is_super()
	run_for(rules, 29.0)
	resting = resting and not rules.is_super()
	run_for(rules, 2.0)
	check(resting and rules.is_super(), "Super tower first works after 30 seconds")
	rules.super_clock = 15.1
	run_for(rules, 29.0)
	check(not rules.is_super(), "then every 45")

	rules = quiet_rules()
	rules.cards = {"enemy_balance": 1, "critical_coin": 7}
	var extra := 0
	for i in 1000:
		extra += int(rules.spawn("drifter").has("extra_coin"))
	check(absi(extra - 330) < 60 and not rules.spawn("brute").has("extra_coin"), "about 33%% of Drifters carry an extra coin (%d of 1,000)" % extra)
	rules.enemies.clear()
	rules._begin_wave(1)
	var waiting := rules._to_spawn.size()
	rules.cards = {}
	rules._begin_wave(1)
	check(waiting > rules._to_spawn.size() * 1.3 and waiting <= rules._to_spawn.size() * 2, "Enemy balance brings nearly twice the Drifters (%d, not %d)" % [waiting, rules._to_spawn.size()])

	rules = quiet_rules()
	rules.cards = {"wave_skip": 7}
	rules.workshop = {"wave_cash": 5, "wave_coins": 5}
	var skips := []
	for i in 2000:
		rules._begin_wave(2)
		rules.cash = 0.0
		rules.coins_earned = 0.0
		rules.wave_earned_cash = 100.0
		var next := rules._next_wave([] as Array[TowerRules.Event])
		skips.append(next)
		if next == 4 and skips.count(4) == 1:
			check(is_equal_approx(rules.cash, 110.0 + rules.value("wave_cash")) and rules.coins_earned > 0.0, "a skipped wave pays its own cash and coins, and 1.1 times the last one's")
	check(absi(skips.count(3) - 1620) < 90 and skips.has(5), "Wave skip works about 19%% of the time, and can repeat (%d skipped)" % (2000 - skips.count(3)))
	rules._begin_wave(1)
	check(range(100).all(func(_i: int) -> bool: return rules._next_wave([] as Array[TowerRules.Event]) == 2), "but not after wave 1")

	rules = quiet_rules()
	rules.cards = {"plasma_cannon": 7}
	var far := rules.spawn("boss", middle + Vector2(rules.value("range") + 60.0, 0))
	rules._step_overlord_cards([] as Array[TowerRules.Event])
	var untouched: bool = far["health"] == far["max_health"]
	far["pos"].x = middle.x + rules.value("range") + far["size"] + 10.0
	rules._step_overlord_cards([] as Array[TowerRules.Event])
	rules._step_overlord_cards([] as Array[TowerRules.Event])
	check(untouched and is_equal_approx(far["health"], far["max_health"] * 0.46), "Plasma cannon fires once, just before the Overlord is in range")

	# Slots, padlocks and sets.
	check(GameSettings.TOWER_CARD_SLOTS.size() == 22 and GameSettings.TOWER_CARD_SLOTS.reduce(func(a: int, b: int) -> int: return a + b) == 58400, "22 slots cost 58,400 gems")
	check(GameSettings.TOWER_CARDS.size() == 31 and GameSettings.TOWER_CARDS.values().filter(func(card: Dictionary) -> bool: return card.has("locked")).size() == 10, "31 cards, 10 with a padlock")
	progress = TowerProgress.new()
	progress.card_slots = 3
	for id in ["nuke", "keen_edge", "spyglass"]:
		progress.copies[id] = 3
	progress.toggle_card("nuke")
	progress.toggle_card("keen_edge")
	progress.presets[1] = ["spyglass", "nuke"]
	progress.presets[2] = ["spyglass"]
	rules = quiet_rules()
	rules.cards = progress.equipped_levels()
	progress.saved_run = rules.save_run()
	check(not progress.toggle_card("nuke") and progress.toggle_card("spyglass") and progress.saved_run["cards"] == {"nuke": 2, "keen_edge": 2, "spyglass": 2}, "a run in progress takes card changes, but not padlocked ones")
	check(not progress.use_preset(2) and progress.use_preset(1) and progress.saved_run["cards"].keys() == ["spyglass", "nuke"], "and only sets with the same padlocked cards")
	rules.spawn("gremlin")
	progress.saved_run = rules.save_run()
	check(not progress.toggle_card("spyglass") and not progress.use_preset(0), "nothing changes while a fleet is on the field")
	progress.saved_run = {}
	check(progress.use_preset(2) and progress.toggle_card("nuke"), "between runs everything can change")
	progress.rename_preset(1, "  Farming coins all night ")
	progress.rename_preset(2, " ")
	check(progress.preset_names[1] == "Farming coin" and progress.preset_names[2] == "Set 3", "sets can be renamed, up to 12 letters")

	rules = quiet_rules()
	rules.ultimates = {"aegis": {"block": 0, "amplify": 0, "cooldown": 0}}
	var whole := rules.value("health")
	rules.health = whole
	rules._hurt_tower(whole * 0.1, [] as Array[TowerRules.Event])
	check(is_equal_approx(rules.health, whole * 0.925), "the Aegis blocks 25% of every hit")

	var moved := []
	for cards in [{}, {"cold_ring": 1}]:
		rules = quiet_rules()
		rules.cards = cards
		enemy = rules.spawn("drifter", middle + Vector2(120, 0))
		enemy["health"] = 1e6
		run_for(rules, 1.0)
		moved.append(120.0 - (enemy["pos"].x - middle.x))
	check(absf(moved[1] - moved[0] * 0.87) < 0.05, "Cold ring slows enemies in range by 13%% (%.2f, not %.2f)" % [moved[1], moved[0]])


# --- The Lab ---

func _lab_checks() -> void:
	var now := [1000.0]
	var progress := TowerProgress.new()
	progress.reach_wave(1, 30) # the Lab is open
	progress.clock = func() -> float: return now[0]
	check(not progress.start_research("damage"), "research needs coins")
	progress.coins = 1000
	check(progress.start_research("damage") and progress.coins == 1000 - 30, "starting research takes its coins")
	check(not progress.start_research("damage") and not progress.start_research("health"), "one slot runs one piece of research")
	now[0] += 15 - 1
	check(progress.finish_research().is_empty() and progress.labs["damage"] == 0 and is_equal_approx(progress.time_left("damage"), 1.0), "it isn't done early")
	now[0] += 1
	check(progress.finish_research() == ["damage"] and progress.labs["damage"] == 1 and progress.research.is_empty(), "it's done when the time is up")
	progress.gems = 100
	check(progress.buy_lab_slot() and progress.gems == 0 and progress.start_research("health") and progress.start_research("regen"), "100 gems open a second lab, to run two at once")
	check(progress.job_in(0)["id"] == "health" and progress.job_in(1)["id"] == "regen", "each in its own lab")
	check(not progress.rush("health"), "rushing takes gems")
	progress.gems = 10
	check(progress.rush("health") and progress.gems == 9 and progress.finish_research() == ["health"] and progress.is_researching("regen"), "and finishes that one straight away")
	check(progress.start_research("health") and progress.job_in(0)["id"] == "health", "the next one uses the empty lab")
	check(not progress.research_open("lab_speed") and not progress.research_open("round_stats"), "Lab speed and More round stats wait for their milestones")
	progress.reach_wave(1, 250)
	check(progress.research_open("lab_speed") and progress.research_open("round_stats") and not progress.research_open("presets"), "waves 150 and 250 open them")
	# Ciaran's Labs screenshots, with 5 levels of Lab speed and 3 of discount:
	# research, level it has, coins and seconds shown. They can be half a minute
	# out, because the tables leave off the seconds.
	for row in [["start_cash", 0, 30, 13], ["lab_discount", 3, 517, 2429], ["lab_speed", 5, 2070, 6120], ["damage", 0, 30, 13], ["cash_bonus", 0, 40, 18],
			["wave_coins", 5, 1330, 4380], ["defence_flat", 7, 3140, 8640], ["round_stats", 0, 247740, 39240], ["presets", 0, 346840, 45420]]:
		var coins := GameSettings.tower_lab_cost(row[0], row[1], 3)
		var time := GameSettings.tower_lab_time(row[0], row[1], 5)
		check(absf(coins - row[2]) <= maxf(1.0, row[2] * 0.01) and absf(time - row[3]) <= maxf(1.0, row[3] * 0.015), "%s level %d costs %d coins and takes %s, as in the screenshot" % [row[0], row[1] + 1, coins, GameSettings.tower_time_text(time)])
	# Ciaran's table for Damage research: level, days, hours, minutes, coins, value.
	for row in [[2, 0, 0, 6, 71, "×1.04"], [6, 0, 1, 20, 1340, "×1.12"], [13, 0, 8, 34, 13350, "×1.26"], [27, 2, 2, 33, 109700, "×1.54"], [38, 4, 19, 55, 288560, "×1.76"],
			[50, 9, 9, 31, 623890, "×2.00"], [64, 17, 2, 1, 1240000, "×2.28"], [77, 26, 17, 18, 2080000, "×2.54"], [91, 40, 0, 15, 3320000, "×2.82"], [100, 50, 5, 52, 4310000, "×3.00"]]:
		var level: int = row[0]
		check(GameSettings.tower_lab_cost("damage", level - 1) == row[4] and is_equal_approx(GameSettings.tower_lab_time("damage", level - 1, 0), ((row[1] * 24 + row[2]) * 60 + row[3]) * 60.0) \
			and GameSettings.tower_lab_text("damage", level) == row[5], "Damage research level %d matches Ciaran's table" % level)
	var research_right := 0
	var range_research := 0 # the same prices and times, for 80 levels
	for row in CRIT_FACTOR_RESEARCH.replace("\n", " ").split("; "):
		var cells := row.split(" ")
		var level := int(cells[0])
		research_right += int(GameSettings.tower_lab_cost("crit_factor", level - 1) == int(cells[4]) and floori(GameSettings.tower_lab_time("crit_factor", level - 1, 0) / 60.0 + 0.001) == (int(cells[1]) * 24 + int(cells[2])) * 60 + int(cells[3]) \
			and GameSettings.tower_lab_text("crit_factor", level) == "×%.2f" % (1.0 + 0.03 * level))
		range_research += int(level <= 80 and GameSettings.tower_lab_cost("range", level - 1) == int(cells[4]) and is_equal_approx(GameSettings.tower_lab_time("range", level - 1, 0), GameSettings.tower_lab_time("crit_factor", level - 1, 0)) \
			and GameSettings.tower_lab_text("range", level) == "×%.2f" % (1.0 + 0.02 * level))
	var metre_research := 0
	for row in METRE_RESEARCH.split("; "):
		var cells := row.split(" ")
		var level := int(cells[0])
		metre_research += int(GameSettings.tower_lab_cost("damage_metre", level - 1) == int(cells[4]) and floori(GameSettings.tower_lab_time("damage_metre", level - 1, 0) / 60.0 + 0.001) == (int(cells[1]) * 24 + int(cells[2])) * 60 + int(cells[3]) \
			and GameSettings.tower_lab_text("damage_metre", level) == "×%.2f" % (1.0 + 0.02 * level))
	var super_research := 0
	for i in 50:
		super_research += int(GameSettings.tower_lab_cost("super_chance", i) == SUPER_COINS[i] and floori(GameSettings.tower_lab_time("super_chance", i, 0) / 60.0 + 0.001) == SUPER_CHANCE_MINUTES[i] and GameSettings.tower_lab_text("super_chance", i + 1) == "%.1f%%" % (0.1 * (i + 1)))
	for i in 40:
		super_research += int(GameSettings.tower_lab_cost("super_factor", i) == SUPER_COINS[i] and floori(GameSettings.tower_lab_time("super_factor", i, 0) / 60.0 + 0.001) == SUPER_FACTOR_MINUTES[i] and GameSettings.tower_lab_text("super_factor", i + 1) == "×%.2f" % (1.0 + 0.02 * (i + 1)))
	check(super_research == 90 and GameSettings.TOWER_LABS["super_chance"]["max"] == 50 and GameSettings.TOWER_LABS["super_factor"]["max"] == 40, "every row of both Super critical research tables matches (%d of 90)" % super_research)
	var rend_research := 0
	for row in REND_RESEARCH.split("; "):
		var cells := row.split(" ")
		rend_research += int(GameSettings.tower_lab_cost("rend_max", rend_research) == int(cells[3]) and floori(GameSettings.tower_lab_time("rend_max", rend_research, 0) / 60.0 + 0.001) == (int(cells[0]) * 24 + int(cells[1])) * 60 + int(cells[2]) \
			and GameSettings.tower_lab_text("rend_max", rend_research + 1) == "%d%%" % (825 + 25 * rend_research))
	check(rend_research == 30 and GameSettings.TOWER_LABS["rend_max"]["max"] == 30, "every row of Ciaran's Rend armour limit table matches (%d of 30)" % rend_research)
	var defence_research := 0
	for row in DEFENCE_RESEARCH.split("; "):
		var cells := row.split(" ")
		defence_research += int(GameSettings.tower_lab_cost("defence", defence_research) == int(cells[3]) and floori(GameSettings.tower_lab_time("defence", defence_research, 0) / 60.0 + 0.001) == (int(cells[0]) * 24 + int(cells[1])) * 60 + int(cells[2]) \
			and GameSettings.tower_lab_text("defence", defence_research + 1) == "%.1f%%" % (0.2 * (defence_research + 1)))
	check(defence_research == 50 and GameSettings.TOWER_LABS["defence"]["max"] == 50, "every row of Ciaran's Defence %% research table matches (%d of 50)" % defence_research)
	var leech_research := 0
	for row in [[1, 3, 13, 4500], [1, 6, 5, 7100], [1, 9, 49, 13300], [1, 14, 59, 26700], [1, 22, 5, 50900], [2, 7, 33, 89500], [2, 19, 45, 146100], [3, 11, 5, 224300], [4, 5, 54, 327700], [5, 4, 32, 459900]]:
		leech_research += int(GameSettings.tower_lab_cost("leech_thorns", leech_research) == row[3] and floori(GameSettings.tower_lab_time("leech_thorns", leech_research, 0) / 60.0 + 0.001) == (row[0] * 24 + row[1]) * 60 + row[2] and GameSettings.tower_lab_text("leech_thorns", leech_research + 1) == "%.1f%%" % (0.5 * (leech_research + 1)))
	check(leech_research == 10 and GameSettings.TOWER_LABS["leech_thorns"]["max"] == 10, "every row of Ciaran's Garlic Thorns table matches (%d of 10)" % leech_research)
	for id: String in ORB_RESEARCH:
		var done := 0
		for row: String in ORB_RESEARCH[id].split("; "):
			var cells := row.split(" ")
			done += int(GameSettings.tower_lab_cost(id, done) == int(cells[3]) and floori(GameSettings.tower_lab_time(id, done, 0) / 60.0 + 0.001) == (int(cells[0]) * 24 + int(cells[1])) * 60 + int(cells[2]))
		check(done == GameSettings.TOWER_LABS[id]["max"], "every row of Ciaran's %s research table matches (%d)" % [GameSettings.TOWER_LABS[id]["name"], done])
	check(GameSettings.tower_lab_text("orb_speed", 20) == "+2.00" and GameSettings.tower_lab_text("orb_boss", 10) == "2.0%" and GameSettings.tower_lab_text("shock_size", 20) == "+1.00", "and what they give at the top")
	check(metre_research == 99 and GameSettings.TOWER_LABS["damage_metre"]["max"] == 99, "every row of Ciaran's Damage / metre research table matches (%d of 99)" % metre_research)
	check(range_research == 80 and GameSettings.TOWER_LABS["range"]["max"] == 80, "every row of Ciaran's Range research table matches (%d of 80)" % range_research)
	check(research_right == 99, "every row of Ciaran's Critical factor research table matches (%d of 99)" % research_right)
	for row in [[1, 0, 0, 0, 40, "×1.02"], [2, 0, 0, 9, 83, "×1.04"], [6, 0, 1, 52, 2100, "×1.12"], [17, 1, 1, 6, 70780, "×1.34"], [30, 4, 12, 14, 444900, "×1.60"],
			[39, 8, 20, 53, 1030000, "×1.78"], [55, 21, 12, 8, 3050000, "×2.10"], [72, 42, 23, 59, 7130000, "×2.44"], [88, 72, 0, 17, 13380000, "×2.76"], [99, 97, 10, 36, 19360000, "×2.98"]]:
		var level: int = row[0]
		var minutes := floori(GameSettings.tower_lab_time("lab_speed", level - 1, 0) / 60.0)
		check(GameSettings.tower_lab_cost("lab_speed", level - 1) == row[4] and minutes == (row[1] * 24 + row[2]) * 60 + row[3] and GameSettings.tower_lab_text("lab_speed", level) == row[5], "Lab speed research level %d matches Ciaran's table" % level)
	check(["main", "lab"].all(func(curve: String) -> bool: return GameSettings.TOWER_LAB_TABLES[curve].values().all(func(column: Array) -> bool: return column.size() == (99 if curve == "main" else 98))), "and both tables have every level")
	check(GameSettings.tower_rush_cost(19.0 * 3600 + 58 * 60) == 136 and GameSettings.tower_rush_cost(32 * 60) in [4, 5] and GameSettings.tower_rush_cost(5) == 1, "Rush costs what the screenshots show")
	var dearer := true
	for id: String in GameSettings.TOWER_LABS:
		for i in GameSettings.TOWER_LABS[id]["max"] - 1:
			dearer = dearer and GameSettings.tower_lab_cost(id, i + 1) > GameSettings.tower_lab_cost(id, i) and GameSettings.tower_lab_time(id, i + 1, 0) > GameSettings.tower_lab_time(id, i, 0)
	check(dearer, "every level costs more and takes longer than the last")
	check(GameSettings.tower_time_text(245) == "4:05" and GameSettings.tower_time_text(4800) == "1h 20m" and GameSettings.tower_time_text(273600) == "3d 4h", "times are written as 4:05, 1h 20m and 3d 4h")

	var rules := quiet_rules()
	var damage := rules.value("damage")
	rules.labs = {"damage": 5, "start_cash": 2}
	check(is_equal_approx(rules.value("damage"), damage * 1.1), "5 levels of Damage research add 10%")
	var top := GameSettings.tower_value("damage", GameSettings.TOWER_UPGRADES["damage"]["max"])
	rules.workshop = {"damage": GameSettings.TOWER_UPGRADES["damage"]["max"]}
	rules.labs["damage"] = 100
	check(is_equal_approx(rules.value("damage"), top * 3.0), "level 100 makes it 3 times as much, even at the Workshop's maximum")
	rules.new_run()
	check(rules.cash == GameSettings.TOWER_START_CASH + 10, "Starting cash research adds to every run")


# --- Saving ---

func _save_checks() -> void:
	var prefs: Node = root.get_node("Prefs")
	var rules := TowerRules.new(11)
	rules.workshop = {"damage": 8, "health": 8}
	rules.cards = {"keen_edge": 1}
	rules.new_run()
	rules._begin_wave(12)
	run_for(rules, 14.0)
	rules.buy("damage")

	var progress := TowerProgress.new(prefs)
	progress.reach_wave(1, 30) # the Lab is open
	progress.coins = 500
	progress.add_card("cold_ring")
	progress.toggle_card("cold_ring")
	progress.add_card("keen_edge")
	progress.start_research("cash_bonus")
	progress.saved_run = rules.save_run()
	progress.save()
	prefs.load_settings() # read the file again, as when the game is reopened
	var again := TowerProgress.new(prefs)
	check(again.coins == progress.coins and again.copies["cold_ring"] == 1 and again.equipped == ["keen_edge"] and again.is_researching("cash_bonus"), "coins, the run's cards and research come back from the file")
	check(not again.saved_run.is_empty(), "so does the run in progress")

	var loaded := TowerRules.new()
	loaded.workshop = rules.workshop
	loaded.load_run(again.saved_run)
	check(loaded.wave == 12 and is_equal_approx(loaded.wave_time, rules.wave_time) and is_equal_approx(loaded.health, rules.health) and is_equal_approx(loaded.cash, rules.cash) and loaded.kills == rules.kills, "a run carries on at the same wave, health and cash")
	check(loaded.bought == rules.bought and loaded.cards == rules.cards, "with the same upgrades and cards")
	check(loaded.enemies.size() == rules.enemies.size() and rules.enemies.size() > 0 and loaded.enemies[0]["pos"].is_equal_approx(rules.enemies[0]["pos"]) and loaded._to_spawn == rules._to_spawn, "and the same enemies (%d), with the rest still to come" % loaded.enemies.size())
	run_for(loaded, 40.0)
	check(loaded.over or loaded.wave > 12, "and it plays on normally")

	var broken: Dictionary = rules.save_run()
	broken["enemies"] = [{"kind": "dragon"}]
	check(not TowerRules.is_good_save(broken) and not TowerRules.is_good_save({}) and not TowerRules.is_good_save({"wave": 3}), "a damaged save is spotted")
	prefs.set_value(GameSettings.TOWER_RUN_KEY, broken)
	prefs.set_value(GameSettings.TOWER_CARDS_KEY, {"copies": {"keen_edge": 999}, "equipped": ["dragon", "keen_edge"], "slots": 50})
	again = TowerProgress.new(prefs)
	check(again.saved_run.is_empty() and again.equipped == ["keen_edge"] and again.card_slots == GameSettings.TOWER_CARD_SLOTS.size(), "and ignored, without losing the rest")

	# A save from before the new Workshop, Cards and Lab.
	prefs.set_values({GameSettings.TOWER_CARDS_KEY: {"copies": {"keen_edge": 10, "spyglass": 2}, "equipped": ["keen_edge", "spyglass"], "slots": 3},
		GameSettings.TOWER_WORKSHOP_KEY: {"damage": 9, "range": 4, "free_upgrade": 5}, GameSettings.TOWER_BEST_KEY: 120, GameSettings.TOWER_UNLOCKS_KEY: [],
		GameSettings.TOWER_LAB_KEY: {"levels": {"damage": 6, "start_cash": 3, "lab_speed": 2}, "slots": 2, "research": [{"id": "health", "time": 60.0, "finish": 0.0}, {"id": "regen", "time": 60.0, "finish": 0.0}]}})
	again = TowerProgress.new(prefs)
	check(again.card_level("keen_edge") == 4 and again.card_level("spyglass") == 1 and again.card_slots == 3 and again.equipped.size() == 2, "an older save keeps its card levels, slots and equipped cards")
	check(again.workshop["damage"] == 9 and again.workshop["range"] == 9 and again.is_open("range") and not again.is_open("multishot") and again.workshop["free_attack"] == 10 and again.workshop["free_utility"] == 10, "its Workshop levels, with what it had bought unlocked")
	check(again.is_open("defence") and again.is_open("defence_flat") and again.is_open("thorns"), "Defence %, Defence absolute and Thorn damage stay open in a save from when they always were")
	again.unlocks.erase("defence")
	again.save()
	check(not TowerProgress.new(prefs).is_open("defence") and TowerProgress.new(prefs).is_open("range"), "but not in a newer save that hasn't bought them")
	again.unlocks.append("defence")
	again.save()
	check(again.labs["damage"] == 6 and again.labs["start_cash"] == 12 and again.labs["lab_speed"] == 5 and again.research_open("lab_speed") and again.lab_slots == 2, "its Lab levels, worth the same as before")
	check(again.job_in(0)["id"] == "health" and again.job_in(1)["id"] == "regen" and again.finish_research().size() == 2, "and its research, still running")
	again.add_history({"tier": 1, "wave": 9, "coins": 5, "kills": 6, "time": 7.0})
	again.save()
	var twice := TowerProgress.new(prefs)
	check(twice.workshop == again.workshop and twice.labs == again.labs and twice.copies == again.copies and twice.history == again.history, "carrying over happens only once")

	DirAccess.remove_absolute(prefs.path)
	prefs.load_settings()


## Whole runs, at the slowest and fastest speeds.
## Damage / metre and Multishot targets, in a fight.
func _far_shot_checks() -> void:
	var none: Array[TowerRules.Event] = []
	var rules := quiet_rules()
	rules.workshop = {"damage_metre": 200}
	rules.labs = {"damage_metre": 50}
	check(is_equal_approx(rules.value("damage_metre"), 0.118), "research multiplies Damage / metre")
	for metres: Array in [[20.0, 20], [20.9, 20], [21.0, 21], [0.4, 0], [-1.0, 0]]:
		rules.enemies.clear()
		rules.bolts.clear()
		rules._shot_timer = 0.0
		var enemy := rules.spawn("brute")
		enemy["health"] = 1e9
		enemy["pos"] = rules.centre() + Vector2(metres[0] * GameSettings.TOWER_METRE + enemy["size"], 0)
		rules._step_shooting(0.0, none)
		var times: float = rules.bolts[0]["damage"] / rules.strength() / (rules.value("crit_factor") if rules.bolts[0]["critical"] else 1.0)
		check(rules.metres_to(enemy) == metres[1] and is_equal_approx(times, 1.0 + 0.118 * metres[1]), "%.1f m away counts as %d m (×%.2f)" % [metres[0], metres[1], times])
	rules.workshop = {"multishot_targets": 7}
	rules.gear["plus"] = {"multishot": 1.0}
	rules.enemies.clear()
	rules.bolts.clear()
	rules._shot_timer = 0.0
	for i in 12:
		rules.spawn("drifter", rules.centre() + Vector2.from_angle(i * 0.5) * 80.0)["health"] = 1e9
	rules._step_shooting(0.0, none)
	check(rules.bolts.size() == 9, "all 7 levels of Multishot targets shoot at 9 enemies (%d)" % rules.bolts.size())
	rules.workshop = {"rapid_time": 99}
	rules.gear["plus"] = {"rapid_chance": 1.0}
	rules._shot_timer = 0.0
	rules.enemies[0]["incoming"] = 0.0
	rules._step_shooting(0.0, none)
	check(is_equal_approx(rules.rapid_time, 5.55) and rules.haste() == 4.0 and is_equal_approx(rules._shot_timer, 0.25 / rules.value("attack_speed")), "Rapid fire shoots 4 times as fast for 5.55 s")
	rules.rapid_time = 2.0
	rules._shot_timer = 0.0
	rules._step_shooting(0.0, none)
	check(rules.rapid_time == 2.0, "and doesn't start again while it's going")
	# Super criticals: only when a critical lands.
	rules.workshop = {"super_chance": 100, "super_factor": 120}
	rules.labs = {"super_chance": 50, "super_factor": 40}
	check(is_equal_approx(rules.value("super_chance"), 0.25) and is_equal_approx(rules.value("super_factor"), 22.8), "research takes Super criticals to 25%% and ×22.8 (×%.2f)" % rules.value("super_factor"))
	rules.labs = {}
	var kinds := {}
	for crit: float in [1.0, -1.0]:
		rules.gear["plus"] = {"crit_chance": crit, "super_chance": 0.3}
		for i in 60:
			rules.bolts.clear()
			rules.enemies.clear()
			rules.spawn("drifter", rules.centre() + Vector2(60, 0))["health"] = 1e9
			rules._shot_timer = 0.0
			rules._step_shooting(0.0, none)
			kinds[[crit > 0.0, rules.bolts[0]["super"]]] = rules.bolts[0]["strength"] / rules.strength()
	check(kinds.size() == 3 and is_equal_approx(kinds[[true, false]], rules.value("crit_factor")) and is_equal_approx(kinds[[true, true]], rules.value("crit_factor") * 13.2) and kinds[[false, false]] == 1.0, "a super critical does Critical factor × Super critical factor, and only on a critical")

	rules.labs = {"perk_bonus": 25, "improve_trades": 10}
	check(is_equal_approx(snappedf(rules.perks.standard_value(rules, "regen", 5), 0.01), 5.94) and rules.perks.text(rules, "t_regen", 1).begins_with("Health regen ×8.8"), "with all the research, the regen perks give ×5.94 and ×8.8, as Ciaran sent")
	rules.labs = {}

	# Everything that adds to Defence %: 49.5 + 4.6 + 11 + 25 + 8 is just past the 98% limit.
	rules.workshop = {"defence": 99}
	check(is_equal_approx(rules.value("defence"), 0.495), "the Workshop gives 49.5% Defence")
	rules.labs = {"defence": 23, "perk_bonus": 25}
	check(is_equal_approx(rules.value("defence"), 0.541), "level 23 of the research adds 4.6%")
	rules.cards = {"extra_defence": 7}
	check(is_equal_approx(rules.value("defence"), 0.651), "the card adds 11% at most")
	rules.perks.state["taken"] = {"defence": 5}
	rules.perks.refresh(rules)
	check(is_equal_approx(rules.value("defence"), 0.901), "the perk adds 25% at most")
	rules.gear["plus"] = {"defence": 0.08}
	check(rules.value("defence") == 0.98, "and a module's 8% takes it to the 98% limit")
	rules.cards = {}
	rules.labs = {}
	rules.perks.state["taken"].clear()
	rules.perks.refresh(rules)
	var fresh := TowerProgress.new()
	fresh.coins = 75
	check(not fresh.is_open("defence") and fresh.next_unlock("defence") == "defence" and fresh.buy_unlock("defence") and fresh.is_open("defence") and fresh.is_open("defence_flat") and fresh.coins == 0, "75 coins open Defence % and Defence absolute")
	fresh.coins = 500
	check(fresh.next_unlock("defence") == "thorns" and fresh.buy_unlock("defence") and fresh.coins == 0 and fresh.is_open("thorns") and fresh.next_unlock("defence") == "life_steal", "then 500 open Thorn damage")
	fresh.coins = 122000
	for entry: Array in [["life_steal", 120000], ["knockback", 115000], ["orbs", 100000], ["shock", 0]]:
		check(fresh.next_unlock("defence") == entry[0] and fresh.buy_unlock("defence") and fresh.coins == entry[1], "then %s" % GameSettings.TOWER_UNLOCKS[entry[0]]["name"])
	check(fresh.is_open("orb_speed") and fresh.is_open("orbs") and fresh.is_open("shock_size") and fresh.is_open("shock_time") and fresh.next_unlock("defence") == "", "and that's the last of the Defence tab")

	# Ciaran's example: 100 damage, 25% Defence and 50 Defence absolute leave 25.
	rules.workshop = {"defence": 50}
	rules.gear["plus"] = {"defence_flat": 50.0}
	rules.health = 1000.0
	rules._hurt_tower(100.0, none)
	check(is_equal_approx(rules.health, 975.0), "100 damage, less 25%% and then 50, leaves 25 (%s)" % (1000.0 - rules.health))
	rules.workshop = {"defence_flat": 100}
	rules.gear["plus"] = {}
	rules.labs = {"defence_flat": 100}
	rules.cards = {"fortress": 7}
	check(is_equal_approx(rules.value("defence_flat"), 1020.0 * 4.0 * 2.2), "the Fortress card multiplies Defence absolute along with the Lab")
	rules.labs = {}
	rules.cards = {}
	var angry := rules.spawn("drifter")
	var calm: float = rules._hit_strength(angry)
	for i in 3:
		rules._heat_up(angry)
	check(is_equal_approx(rules._hit_strength(angry), calm * pow(1.04, 3)) and is_equal_approx(rules._hit_strength(rules.spawn("drifter")), calm), "each hit an enemy lands makes its next ×1.04 as hard, and only its own")
	rules.enemies.clear()

	# Thorns: a blocked hit still sets them off, a Bulwark's field takes 60% off, and a Leech needs research.
	rules.workshop = {"thorns": 50}
	rules.gear["plus"] = {"defence": 2.0, "defence_flat": 1e12, "life_steal": 1.0}
	rules.health = 1.0
	var pricked := rules.spawn("drifter", rules.centre() + Vector2(GameSettings.TOWER_RADIUS + 5, 0))
	pricked["max_health"] = 1000.0
	pricked["health"] = 1000.0
	pricked["hit_timer"] = 0.0
	rules._step_enemies(0.0001, none)
	check(is_equal_approx(pricked["health"], 500.0) and rules.health == 1.0, "a hit that does no damage still sets off Thorns, which don't bring Life steal")
	var guard := rules.spawn("bulwark", pricked["pos"] + Vector2(20, 0))
	rules._thorns(pricked, none)
	check(is_equal_approx(pricked["health"], 300.0), "near a Bulwark, Thorns do 60% less")
	rules.enemies.erase(guard)
	var drainer := rules.spawn("leech")
	var full: float = drainer["health"]
	rules._thorns(drainer, none, 0.0)
	check(drainer["health"] == full, "a Leech isn't pricked without its research")

	# Life steal counts the whole hit, even past what the enemy had left.
	rules.workshop = {"health": 6000}
	rules.gear["plus"] = {"life_steal": 0.01, "crit_chance": -1.0}
	rules.enemies.clear()
	var weakling := rules.spawn("drifter", rules.centre() + Vector2(60, 0))
	weakling["health"] = 1.0
	rules.health = 1.0
	rules.drain_time = 0.0
	rules.bolts.assign([{"pos": weakling["pos"], "from": rules.centre(), "target": weakling, "strength": 1000.0, "damage": 1000.0, "critical": false, "super": false}])
	rules._step_bolts(0.0, none)
	check(is_equal_approx(rules.health, 11.0), "Life steal counts overkill (%s)" % (rules.health - 1.0))

	# Rend armour: only bolts do more, from the next hit on, up to a limit.
	rules.workshop = {"rend_factor": 299}
	rules.unlocks = ["rend"] as Array[String]
	rules.gear["plus"] = {"rend_chance": 1.0, "crit_chance": -1.0}
	rules.enemies.clear()
	var soft := rules.spawn("drifter", rules.centre() + Vector2(60, 0))
	soft["health"] = 1e9
	soft["max_health"] = 1e9
	var took := []
	for i in 3:
		var had: float = soft["health"]
		rules.bolts.assign([{"pos": soft["pos"], "from": rules.centre(), "target": soft, "strength": 10.0, "damage": 10.0, "critical": false, "super": false}])
		rules._step_bolts(0.0, none)
		took.append(snappedf(had - soft["health"], 0.01))
	check(took == [10.0, 13.0, 16.0], "each hit rends the armour for the next (%s)" % [took])
	var hard: float = soft["health"]
	rules._damage_enemy(soft, 10.0, false, none)
	check(is_equal_approx(hard - soft["health"], 10.0), "but only bolts gain from it")
	soft["rend"] = 50.0
	check(rules.rend(soft) == 8.0, "8 times is the most")
	rules.labs = {"rend_max": 30}
	check(rules.rend(soft) == 15.5, "or 15.5 times with all the research")
	rules.labs = {}
	rules.unlocks.clear()

	# Bounce shot: a row of enemies, each 3 m from the next.
	rules.workshop = {"bounce_targets": 1, "bounce_range": 10}
	rules.gear["plus"] = {"bounce_chance": 1.0}
	rules.rapid_time = 0.0
	rules.enemies.clear()
	rules.bolts.clear()
	var row: Array[Dictionary] = []
	for i in 5:
		var enemy := rules.spawn("drifter")
		enemy["health"] = 1e9
		enemy["speed"] = 0.0
		enemy["pos"] = rules.centre() + Vector2(60.0 + i * (enemy["size"] * 2.0 + 2.9 * GameSettings.TOWER_METRE), 0)
		row.append(enemy)
	rules._shot_timer = 0.0
	rules._step_shooting(0.0, none)
	rules._shot_timer = 1e9
	for i in 60:
		rules._step_bolts(0.05, none)
	check(row.map(func(enemy: Dictionary) -> bool: return enemy["health"] < 1e9) == [true, true, true, false, false] and rules.bolts.is_empty(), "a bolt that bounces twice hits 3 enemies")
	check(row.all(func(enemy: Dictionary) -> bool: return absf(enemy["incoming"]) < 0.001), "and nothing is left on its way")
	check(is_equal_approx(1e9 - row[0]["health"], 1e9 - row[2]["health"]), "each for the full damage")
	rules.gear["plus"]["bounce_range"] = -0.2 * GameSettings.TOWER_METRE
	rules.enemies.assign(row)
	for enemy in row:
		enemy["health"] = 1e9
	rules._shot_timer = 0.0
	rules._step_shooting(0.0, none)
	rules._shot_timer = 1e9
	for i in 60:
		rules._step_bolts(0.05, none)
	check(row[1]["health"] == 1e9, "but not when the next is out of reach")
	rules.workshop = {"bounce_targets": 7}
	rules.gear = TowerModules.no_effects()
	rules.labs["perk_bonus"] = 25
	rules.perks.state["taken"]["bounce"] = 3
	rules.perks.refresh(rules)
	check(rules.value("bounce_targets") == 14.0 and rules.perks.text(rules, "bounce", 1) == "+2", "8 targets and 3 perks make 14")
	rules.workshop = {}
	rules.perks.state["taken"].clear()
	check(not rules.perks._available(rules, "standard").has("bounce"), "without Bounce shot unlocked, its perk isn't offered")
	rules.unlocks = ["bounce"] as Array[String]
	check(rules.perks._available(rules, "standard").has("bounce"), "with it, it is")
	var progress := TowerProgress.new()
	progress.unlocks = ["range", "multishot"] as Array[String]
	check(progress.is_open("damage_metre") and progress.is_open("multishot_targets"), "a save with Range and Multishot open has the new ones open too")


## Range research, which can be set lower between runs, and the wider view.
func _range_checks() -> void:
	var prefs: Node = prefs_node()
	var usual: String = prefs.path
	prefs.path = "user://test_tower_range.cfg" # its own save, so the other checks start clean
	DirAccess.remove_absolute(prefs.path)
	prefs.load_settings()
	var progress := TowerProgress.new(prefs_node())
	progress.reach_wave(1, 100)
	check(not progress.research_open("range"), "Range research waits for tier 2, wave 30")
	progress.reach_wave(2, 30)
	check(progress.research_open("range"), "and opens there")
	progress.labs["range"] = 10
	var rules := quiet_rules()
	rules.labs = progress.labs
	rules.lab_choice = progress.lab_choice
	var full := rules.value("range")
	check(is_equal_approx(full, 140.0 * 1.2), "level 10 makes the range 1.2 times as far")
	progress.choose_level("range", 4)
	check(is_equal_approx(rules.value("range"), 140.0 * 1.08) and progress.labs["range"] == 10, "it can be set lower without losing levels")
	progress.save()
	check(TowerProgress.new(prefs_node()).used_level("range") == 4, "which is remembered")
	progress.choose_level("range", 50)
	progress.labs["range"] = 11
	check(progress.used_level("range") == 11, "the highest means the highest, after more research too")
	progress.choose_level("range", -3)
	check(progress.used_level("range") == 0, "and it can't go below 0")
	progress.choose_level("range", 99)
	check(rules.arena() == 1.0, "a normal range keeps the normal view")
	rules.workshop["range"] = 79
	progress.labs["range"] = 80
	var outside := true
	for i in 60:
		outside = outside and rules._distance(rules.spawn("drifter")) > rules.value("range")
	check(rules.arena() > 3.0 and outside, "with the longest range, enemies still start outside it")
	DirAccess.remove_absolute(prefs.path)
	prefs.path = usual
	prefs.load_settings()


func _full_run_checks() -> void:
	for game_speed in [1.0, 5.0]:
		var rules := TowerRules.new(7)
		var most := 0
		for i in 60 * 60 * 30:
			rules.step(FRAME * game_speed)
			most = maxi(most, rules.enemies.size())
			for id in ["damage", "health", "attack_speed", "regen"]:
				rules.buy(id)
			if rules.over:
				break
		check(rules.over and rules.wave >= 5 and rules.wave <= 40 and most <= GameSettings.TOWER_ENEMY_LIMIT, "a first run at x%d with sensible buying ends at a fair wave (%d)" % [game_speed, rules.wave])


# --- Daily missions ---

func _mission_checks() -> void:
	# Tuesday 29 December 2026, 12:19 in Greenwich, as in Ciaran's screenshot.
	var now := [1798546740.0]
	var prefs: Node = root.get_node("Prefs")
	var progress := TowerProgress.new(prefs)
	progress.clock = func() -> float: return now[0]
	progress.update_missions()
	check(progress.missions.size() == 2, "a new player starts with 2 missions")
	check(GameSettings.tower_time_text(progress.next_missions_in()) == "3h 41m" and GameSettings.tower_time_text(progress.week_ends_in()) == "5d 11h", "the clocks match the screenshot: 3h 41m and 5d 11h")
	progress.update_missions()
	check(progress.missions.size() == 2, "and no more arrive until then")
	now[0] += 4 * 3600
	progress.update_missions()
	check(progress.missions.size() == 4, "2 more arrive every 8 hours")
	now[0] -= 20 * 3600
	progress.update_missions()
	check(progress.missions.size() == 4, "moving the clock back brings none")
	now[0] += 3 * 86400
	progress.update_missions()
	var ids := progress.missions.map(func(mission: Dictionary) -> String: return mission["id"])
	check(ids.size() == 8 and ids.all(func(id: String) -> bool: return ids.count(id) == 1), "up to 8, all different")
	check(not ids.has("net") and not ids.has("ray") and not ids.has("research") and not ids.has("spitters"), "none that a new player can't do")

	progress.missions.assign([{"id": "darts", "have": 0}, {"id": "enemies", "have": 0}, {"id": "workshop", "have": 0}])
	progress.count_missions({"dart": 34, "enemies": 60})
	check(progress.missions[0]["have"] == 34 and progress.missions[1]["have"] == 60 and progress.missions_ready() == 0 and progress.claim_mission("darts")["gems"] == 0, "beating enemies counts, and an unfinished mission can't be claimed")
	progress.count_missions({"dart": 5})
	check(progress.missions[0]["have"] == 35 and progress.missions_ready() == 1 and progress.missions_finished == ["Beat 35 Darts"], "35 Darts finish that one")
	progress.coins = 1000
	progress.buy_upgrade("damage")
	check(progress.missions_ready() == 2, "so does buying a Workshop upgrade for its own")
	var again := TowerProgress.new(prefs)
	check(again.missions == progress.missions and again.mission_slot == progress.mission_slot, "missions are saved")
	progress.coins = 0
	progress.gems = 0
	progress.claim_mission("darts")
	check(progress.coins == 25 and progress.gems == 3 and progress.week_done == 1 and progress.missions.size() == 2, "a mission pays 25 coins and 3 gems on tier 1")
	progress.coins = 0
	progress.gems = 0
	progress.stones = 0
	for i in 40:
		progress.missions.assign([{"id": "darts", "have": 35}])
		progress.claim_mission("darts")
	check(progress.coins == 25 * (40 + 64) and progress.gems == 40 * 3 + 320 and progress.stones == 45, "35 in a week open all 7 boxes, once each (%d coins, %d gems, %d stones)" % [progress.coins, progress.gems, progress.stones])
	now[0] += 7 * 86400
	progress.update_missions()
	check(progress.week_done == 0, "and the challenge starts again on Monday")
	progress.reach_wave(1, 100)
	check(progress.mission_coins() == 100, "opening tier 2 makes missions pay more")

	var rules := quiet_rules()
	rules.cash = 1000.0
	rules.buy("damage")
	rules.cards = {"energy_net": 1}
	rules.spawn("boss", rules.centre() + Vector2(80, 0))
	rules._damage_enemy(rules.spawn("dart"), 1e9, false, [] as Array[TowerRules.Event])
	rules.step(FRAME)
	rules._survived_wave([] as Array[TowerRules.Event])
	check(rules.did["battle"] == 1 and rules.did["net"] == 1 and rules.did["dart"] == 1 and rules.did["enemies"] == 1 and rules.did["waves"] == 1, "a run reports everything missions count (%s)" % rules.did)
	var known := ["workshop", "research", "card", "battle", "net", "ray", "waves", "enemies"] + GameSettings.TOWER_ENEMIES.keys()
	check(GameSettings.TOWER_MISSIONS.values().all(func(info: Dictionary) -> bool: return info["count"] in known), "every kind of mission can be counted")
	DirAccess.remove_absolute(prefs.path)
	prefs.load_settings()


# --- The Store ---

func _store_checks() -> void:
	var prefs: Node = root.get_node("Prefs")
	var now := [1798546740.0] # 12:19 in Greenwich
	var progress := TowerProgress.new(prefs)
	progress.clock = func() -> float: return now[0]
	progress.zone = func() -> float: return 3600.0 # and 13:19 for the player
	check(progress.claim_gems() and progress.gems == 50 and not progress.claim_gems() and progress.gems == 50, "50 free gems, once a day")
	check(GameSettings.tower_time_text(progress.next_gems_in()) == "10h 41m", "the next ones come at 00:00 on the player's own clock")
	now[0] += 10 * 3600 + 40 * 60
	check(not progress.gems_ready(), "not a minute before")
	now[0] += 60
	check(progress.claim_gems() and progress.gems == 100, "and on time")
	progress.gems = 0
	progress.stones = 0
	check(progress.claim_pack("holiday") and progress.claim_pack("holiday") and not progress.claim_pack("holiday") and progress.stones == 750 and progress.gems == 750, "the Holiday bundle can be claimed twice")
	progress.gems = 0
	var rules := quiet_rules()
	rules.packs = progress.packs
	check(is_equal_approx(rules.coin_rate(), 1.0), "it doesn't change coins")
	check(progress.claim_pack("starter") and is_equal_approx(rules.coin_rate(), 2.0) and progress.claim_pack("epic") and progress.claim_pack("bonus") and is_equal_approx(rules.coin_rate(), 9.0), "the three coin packs multiply to ×9")
	check(progress.gems == 900 and not progress.claim_pack("starter") and not progress.claim_pack("epic") and not progress.claim_pack("bonus"), "with 900 gems, once each")
	rules._survived_wave([] as Array[TowerRules.Event])
	check(is_equal_approx(rules.coins_earned, 9.0), "and they pay out in a run")
	var again := TowerProgress.new(prefs)
	check(again.packs == progress.packs and again.gem_day == progress.gem_day, "claims are saved")
	DirAccess.remove_absolute(prefs.path)
	prefs.load_settings()


# --- Tiers and milestones ---

func _all_tier_checks() -> void:
	var bonuses := GameSettings.TOWER_TIERS.map(func(info: Dictionary) -> float: return info["coins"])
	check(bonuses == [1.0, 1.8, 2.6, 3.4, 4.2, 5.0, 5.8, 6.6, 7.5, 8.7, 10.3, 12.2, 14.7, 17.6, 21.3, 25.2, 29.1, 33.0, 40.0, 48.0, 60.0, 72.0, 86.0, 103.0], "there are 24 tiers, with the coin bonuses from the table")
	var progress := TowerProgress.new()
	for tier in range(1, 24):
		var needed := 300 if tier >= 15 else 100
		progress.reach_wave(tier, needed - 1)
		var before := progress.tiers_open()
		progress.reach_wave(tier, needed)
		if before != tier or progress.tiers_open() != tier + 1:
			check(false, "wave %d on tier %d opens the next" % [needed, tier])
	check(progress.tiers_open() == 24, "tiers open at wave 100, and from tier 16 at wave 300 of the one before")
	var good := true
	for tier in range(1, 25):
		var opens := 0
		for milestone: Dictionary in GameSettings.TOWER_MILESTONES:
			for column in ["free", "bonus"]:
				var reward := GameSettings.tower_milestone_reward(milestone, column, tier)
				good = good and reward.size() == 1 and not GameSettings.tower_reward_text(reward, tier).is_empty() and (reward.has("opens") or reward.values()[0] > 0)
				if reward.get("opens") == "tier":
					opens += 1
					good = good and milestone["wave"] == GameSettings.tower_unlock_wave(tier + 1)
		good = good and opens == (1 if tier < 24 else 0)
	check(good, "every milestone on every tier gives something, and the right one opens the next tier")
	var tenth: Dictionary = GameSettings.TOWER_MILESTONES[0]
	check(GameSettings.tower_milestone_reward(tenth, "free", 5) == {"coins": 150000} and GameSettings.tower_milestone_reward(tenth, "bonus", 19) == {"coins": 900000000000}, "coins read right, and grow past tier 18")
	for row in [[13, 10], [14, 9], [15, 8], [16, 7], [17, 6], [18, 5], [24, 5]]:
		check(TowerRules.is_boss_wave(row[1], row[0]) and not TowerRules.is_boss_wave(row[1] - 1, row[0]), "Overlords come every %d waves on tier %d" % [row[1], row[0]])
	var rules := quiet_rules()
	rules.tier = 14
	var drops: Array[int] = []
	for number in range(9, 200, 9):
		rules.wave = number
		if rules.spawn("boss").has("stones"):
			drops.append(number)
	check(drops == [54, 108, 153], "stones still come about every 50 waves (%s)" % str(drops))
	progress.workshop["damage"] = 10
	var full := progress.upgrade_cost("damage")
	progress.labs["attack_discount"] = 99
	check(progress.research_open("attack_discount") and progress.upgrade_cost("damage") == roundi(full * 0.703), "tier 2 opens Workshop discounts, which work")
	check(GameSettings.format_number(4.2e17) == "420.0q" and GameSettings.format_number(3e46) == "30.0ad", "very big numbers can be written")


func _tier_checks() -> void:
	var rules := TowerRules.new(1)
	rules.tier = 3
	rules.new_run()
	var enemy := rules.spawn("drifter")
	check(is_equal_approx(enemy["health"], GameSettings.tower_enemy_health(1) * 60.0) and is_equal_approx(enemy["damage"], GameSettings.tower_enemy_damage(1) * 60.0), "tier 3 enemies are 60 times as tough and hit 60 times as hard")
	rules._survived_wave([] as Array[TowerRules.Event])
	check(is_equal_approx(rules.coins_earned, 2.6), "and coins are multiplied by 2.6")
	var saved := rules.save_run()
	var other := TowerRules.new(1)
	other.load_run(saved)
	check(TowerRules.is_good_save(saved) and other.tier == 3, "a saved run remembers its tier")
	saved.erase("tier")
	other.load_run(saved)
	check(TowerRules.is_good_save(saved) and other.tier == 1, "a run saved before tiers carries on as tier 1")
	saved["tier"] = 99
	check(not TowerRules.is_good_save(saved), "a run on a tier that doesn't exist is spotted")

	var prefs: Node = root.get_node("Prefs")
	prefs.set_values({GameSettings.TOWER_BEST_KEY: 540, GameSettings.TOWER_TIERS_KEY: {}, GameSettings.TOWER_MILESTONES_KEY: []})
	var progress := TowerProgress.new(prefs)
	check(progress.best(1) == 540 and progress.tiers_open() == 2, "a best wave from before tiers counts for tier 1")
	check(progress.milestones_ready().size() == 16, "and its milestones can be claimed")
	var won := progress.claim_milestones()
	check(won["coins"] == 40 + 50 + 150 + 300 + 300 + 400 + 600 + 1500 + 8000 + 2500 + 30000 + 100000 and won["gems"] == 20 + 10 + 30 + 20 + 40 + 50 + 45 + 50 + 55 and progress.gems == won["gems"], "claiming pays the coins and gems (%s)" % won)
	check(progress.claim_milestones()["coins"] == 0, "but only once")
	progress.choose_tier(5)
	var again := TowerProgress.new(prefs)
	check(again.tier == 2 and again.best(1) == 540 and again.milestones_ready().is_empty(), "the tier, best waves and claims are saved")
	again.reach_wave(2, 10)
	check(again.claim_milestones()["coins"] == 600, "tier 2 has its own milestone rewards")
	_all_tier_checks()

	var new_player := TowerProgress.new()
	new_player.coins = 1000
	new_player.gems = 1000
	check(not new_player.start_research("damage") and not new_player.buy_lab_slot() and new_player.gems == 1000, "a new player's Lab is shut")
	new_player.labs["health"] = 1
	check(new_player.lab_open(), "anyone who has already used the Lab keeps it")
	prefs.set_values({GameSettings.TOWER_BEST_KEY: 0, GameSettings.TOWER_TIERS_KEY: {}, GameSettings.TOWER_MILESTONES_KEY: [], GameSettings.TOWER_LAB_KEY: {}, GameSettings.TOWER_CARDS_KEY: {}, GameSettings.TOWER_COINS_KEY: 0, GameSettings.TOWER_GEMS_KEY: 0, GameSettings.TOWER_STONES_KEY: 0, GameSettings.TOWER_UNLOCKS_KEY: []})


# --- The real screen ---

## The main menu of a new player; ends in the Workshop.
func _menu_checks(game: Control) -> void:
	var menu: Control = game.menu
	check(game.state == game.State.MENU and menu.visible and not game.board.is_visible_in_tree() and menu.coins_label.text == "12", "the game opens on its main menu, with your saved coins")
	check(menu.battle_button.text == "START BATTLE" and not menu.new_run_button.visible and menu.highest_label.text == "Highest wave: none yet", "a new player sees Start battle")
	await press(KEY_E)
	check(game.progress.tier == 1, "a tier that isn't open can't be picked")
	game.progress.reach_wave(1, 100)
	await press_pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(game.progress.tier == 2 and menu.tier_label.text == "Tier 2" and menu.bonus_label.text == "×1.80", "reaching wave 100 opens tier 2, and RB picks it")

	check(game.nav_dots["Store"].visible and menu.gems_note.text == "Free!", "the menu says when free gems are waiting")
	game.nav_buttons["Store"].pressed.emit()
	var shop: Control = game.store_screen
	shop.gems_button.pressed.emit()
	shop.packs["starter"]["button"].pressed.emit()
	check(game.state == game.State.STORE and shop.visible and game.progress.gems == 200 and is_equal_approx(game.rules.coin_rate(), 3.6) and shop.gems_button.text == "Claimed", "the Store gives the day's gems and a pack")
	await press(KEY_ESCAPE)
	check(game.state == game.State.MENU and not game.nav_dots["Store"].visible and menu.gems_note.text != "Free!", "Esc goes back to the main menu")
	game.progress.packs["starter"] = 0
	game.progress.gems = 0

	menu.missions_button.pressed.emit()
	var missions: Control = game.missions_screen
	check(game.state == game.State.MISSIONS and missions.visible and missions.cards[1]["card"].visible and not missions.cards[2]["card"].visible, "Missions opens, with 2 to do")
	game.progress.missions.assign([{"id": "darts", "have": 34}])
	game.rules.did = {"dart": 1}
	await process_frame
	await process_frame
	check(missions.cards[0]["claim"].visible and game.banner.text == "Mission done: Beat 35 Darts", "a finished mission is announced and can be claimed")
	missions.cards[0]["claim"].pressed.emit()
	check(game.progress.coins == 12 + 100 and game.progress.gems == 3 and missions.empty_label.visible, "Claim pays for it")
	game.progress.coins = 12
	game.progress.gems = 0
	await press(KEY_ESCAPE)
	check(game.state == game.State.MENU, "Esc goes back to the main menu")

	menu.milestones_button.pressed.emit()
	await process_frame
	check(menu.milestone_box.visible and menu.claim_button.text == "Claim all (10)", "Milestones shows how many you can claim")
	menu.claim_button.pressed.emit()
	await process_frame
	check(game.progress.coins == 12 + 11340 and game.progress.gems == 170 and not menu.claim_button.visible and menu.milestones_button.text == "MILESTONES", "Claim all pays both columns")
	game.progress.missions.clear() # so none finish during the checks after this
	await press(KEY_ESCAPE)
	check(not menu.milestone_box.visible and game.state == game.State.MENU, "Esc closes Milestones")
	menu.settings_button.pressed.emit()
	await process_frame
	await press(KEY_E)
	await press(KEY_ESCAPE)
	await process_frame
	check(not menu.settings_open() and game.state == game.State.MENU and current_scene == game, "Settings opens on top, and Esc closes only that")

	menu.battle_button.pressed.emit()
	check(game.state == game.State.PLAYING and game.rules.tier == 2 and not menu.visible and game.tier_note.text == "Tier 2" and game.wave_label.text == "Wave 1", "Start battle plays the tier you picked")
	await press(KEY_ESCAPE)
	game.pause_box.get_node("%MainMenu").pressed.emit()
	await press(KEY_Q)
	check(game.state == game.State.MENU and menu.battle_button.text == "RESUME BATTLE\nTier 2, wave 1" and menu.new_run_button.text == "New run on tier 1", "Main menu saves the run, and a new run can use another tier")
	menu.new_run_button.pressed.emit()
	check(game.new_run_box.visible, "a new run asks before ending the saved one")
	await press(KEY_ESCAPE)
	menu.battle_button.pressed.emit()
	check(game.state == game.State.PLAYING and game.rules.tier == 2 and game.progress.tier == 2, "Resume battle carries on with the run's own tier")
	game.rules._begin_wave(99)
	game.rules.wave_time = GameSettings.TOWER_WAVE_TIME + GameSettings.TOWER_BREAK_TIME - 0.05
	await wait_seconds(0.2)
	check(game.rules.wave == 100 and game.progress.tiers_open() == 3, "wave 100 on tier 2 opens tier 3")
	game.rules.health = 1e9
	await wait_seconds(2.6)
	check(game.banner.text.begins_with("Tier 3 is open"), "and says so, after the Overlord's warning")
	game._give_up()
	await press(KEY_ESCAPE)
	check(game.state == game.State.MENU and menu.battle_button.text == "START BATTLE", "Esc in the Workshop goes to the main menu")

	# Back to a new player for the checks after this.
	game.progress.coins = 60
	game.progress.gems = 0
	game.progress.tier = 1
	game.progress.bests.fill(0)
	game.progress.claimed.fill(0)
	for id in game.progress.copies:
		game.progress.copies[id] = 0
	game.nav_buttons["Workshop"].pressed.emit()


func _screen_checks() -> void:
	var prefs: Node = root.get_node("Prefs")
	prefs.set_value(GameSettings.TOWER_COINS_KEY, 12)
	var game: Control = load("res://scenes/tower.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	check(root.content_scale_size == Vector2i(540, 960) and game.phone.size.x == TowerUI.WIDTH and game.phone.size.y >= TowerUI.HEIGHT - 1, "it's a tall screen in the middle (%s)" % game.phone.size)
	await _menu_checks(game)
	check(game.state == game.State.WORKSHOP and game.workshop_card.visible and not game.menu.visible and game.progress.coins == 60, "the Workshop tab opens the Workshop with your saved coins")
	var price := GameSettings.tower_coin_cost("damage", 0)
	await press(KEY_1)
	check(game.progress.workshop["damage"] == 1 and game.progress.coins == 60 - price, "1 buys Damage in the Workshop with coins")
	check(int(prefs.get_value(GameSettings.TOWER_WORKSHOP_KEY, {}).get("damage", 0)) == 1 and prefs.get_value(GameSettings.TOWER_COINS_KEY, 0) == 60 - price, "the Workshop level and coins are saved")
	game.progress.coins = 0
	await press(KEY_1)
	check(game.progress.workshop["damage"] == 1 and game.progress.coins == 0, "you can't buy without enough coins")

	game.start_button.pressed.emit()
	check(game.state == game.State.PLAYING and not game.workshop_card.visible and game.rules.level("damage") == 1, "Start run begins with the Workshop upgrade")
	await press(KEY_1)
	check(game.rules.bought["damage"] == 1 and game.progress.workshop["damage"] == 1, "in a run, 1 buys Damage with cash and leaves the Workshop alone")
	game.rules.cash = 1000.0
	game.upgrade_buttons[1].pressed.emit()
	check(game.rules.bought["attack_speed"] == 1, "clicking an upgrade button buys it")
	game.upgrade_buttons[0].get_node("About").pressed.emit()
	var tip: Control = game.tip_box
	check(tip.visible and tip.title.text == "Damage" and tip.facts.get_child(0).get_child(1).text == str(game.rules.level("damage")) and tip.facts.get_child(1).get_child(1).text == "6000" and game.rules.bought["damage"] == 1, "clicking its name says what it does, and doesn't buy it")
	game.tip_box.close()
	for spot in [game.upgrade_buttons[0].get_node("About"), game.upgrade_buttons[0].get_node("%Price")]: # real clicks: the name, then the price
		await wait_seconds(0.1)
		var level: int = game.rules.bought["damage"]
		for down in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = down
			click.position = spot.get_global_rect().get_center()
			click.global_position = click.position
			root.push_input(click, true)
			await process_frame
		var on_name: bool = spot.name == "About"
		check(tip.visible == on_name and game.rules.bought["damage"] == level + int(not on_name), "a mouse click on the %s" % ("name opens the box" if on_name else "price buys"))
		game.tip_box.close()
	game.upgrade_buttons[0].get_node("About").pressed.emit()
	var clock: float = game.rules.wave_time
	await wait_seconds(0.2)
	check(game.rules.wave_time == clock, "the run waits while you read")
	await press(KEY_ESCAPE)
	check(not tip.visible and game.state == game.State.PLAYING, "Esc closes it without pausing")
	game.upgrade_buttons[1].grab_focus()
	await press_pad(JOY_BUTTON_Y)
	check(tip.visible and tip.title.text == "Attack speed" and tip.is_ancestor_of(root.gui_get_focus_owner()), "Y on a controller opens it too")
	await press_pad(JOY_BUTTON_A)
	await process_frame
	check(not tip.visible and game.upgrade_buttons[1].has_focus(), "A closes it, back on the same upgrade")
	await press(KEY_T)
	check(tip.visible, "and so does T")
	await press(KEY_T)
	check(not tip.visible, "which closes it again")
	await press(KEY_E)
	check(game.tab == "defence" and game.upgrade_buttons[0].get_node("%Name").text == "Health", "E opens the Defence tab")
	await press_pad(JOY_BUTTON_LEFT_SHOULDER)
	check(game.tab == "attack", "LB on a controller goes back a tab")
	game.tab_buttons["utility"].pressed.emit()
	check(game.tab == "utility", "clicking a tab opens it")

	await press(KEY_I)
	var stopped: float = game.rules.wave_time
	await wait_seconds(0.3)
	var info: Control = game.info_box
	check(info.visible and info.box.get_node("%Title").text == "Tier 1 - Wave 1" and info.rows["drifter"][0].text == "100%" and info.rows["boss"][0].text == "0%" and game.rules.wave_time == stopped, "I opens the wave information, and the game waits")
	info.tabs["stats"].pressed.emit()
	check(info.pages["stats"].visible and not info.pages["wave"].visible, "which has a page of statistics")
	await press(KEY_ESCAPE)
	check(not info.visible and game.state == game.State.PLAYING, "and Esc closes")
	await press(KEY_EQUAL)
	check(game.speed() == 1.5, "+ speeds the game up")
	game.rules.health = 1e6
	var time: float = game.rules.wave_time
	await wait_seconds(1.0)
	check(absf(game.rules.wave_time - time - 1.5) < 0.1, "×1.5 speed really is 1.5 times as fast")
	await press(KEY_MINUS)
	await press(KEY_MINUS)
	check(game.speed() == 1.0, "- slows it down, but not below ×1")
	for i in 8:
		await press(KEY_EQUAL)
	time = game.rules.wave_time
	await wait_seconds(1.0)
	check(game.speed() == 5.0 and absf(game.rules.wave_time - time - 5.0) < 0.2, "speed goes up to ×5, and no further")
	game._change_speed(-8)

	await press(KEY_ESCAPE)
	check(game.state == game.State.PAUSED and game.pause_box.visible, "Esc pauses")
	time = game.rules.wave_time
	await press(KEY_1)
	await wait_seconds(0.3)
	check(game.rules.wave_time == time and game.rules.bought["cash_bonus"] == 0, "nothing moves and nothing is bought while paused")
	await press(KEY_ESCAPE)
	check(game.state == game.State.PLAYING, "Esc again carries on")
	await press_pad(JOY_BUTTON_START)
	await press_pad(JOY_BUTTON_B)
	check(game.state == game.State.PLAYING, "Start pauses and B carries on, on a controller")

	game.rules.coins_earned = 7.6
	game.rules.wave = 6
	game.rules.health = -1.0
	await wait_seconds(0.1)
	check(game.state == game.State.OVER and not game.over_box.visible, "the tower falling ends the run")
	await wait_seconds(1.2)
	check(game.over_box.visible and game.over_note.text == "New best wave!", "the end box shows after a moment, with the new best wave")
	check(game.progress.coins == 7 and prefs.get_value(GameSettings.TOWER_COINS_KEY, 0) == 7 and prefs.get_value(GameSettings.TOWER_BEST_KEY, 0) == 6, "the run's coins and best wave are saved")
	game.over_box.get_node("%Workshop").pressed.emit()
	check(game.state == game.State.WORKSHOP and game.progress.coins == 7 and game.rules.enemies.is_empty(), "Workshop goes back to spend them, counted once")

	game.start_button.pressed.emit()
	game.rules.coins_earned = 3.0
	await press(KEY_ESCAPE)
	game.pause_box.get_node("%GiveUp").pressed.emit()
	check(game.state == game.State.WORKSHOP and game.progress.coins == 10, "giving up keeps the run's coins")
	check(not game.continue_button.visible and game.progress.saved_run.is_empty(), "and leaves no run to continue")

	# Perks in a run, and their screen.
	check(not game.perk_button.visible, "there's no Perks button until they're researched")
	var best_before: int = game.progress.bests[0]
	game.progress.labs["unlock_perks"] = 1
	game.progress.saved_run = {}
	game._start_run()
	game.rules._to_spawn.clear()
	game.rules.wave = 200
	game.rules.perks.refresh(game.rules)
	await wait_seconds(0.1)
	check(game.perk_button.visible and game.perk_button.text.contains("Choose"), "wave 200 brings a perk to choose")
	await press(KEY_P)
	var wave_time: float = game.rules.wave_time
	await wait_seconds(0.2)
	check(game.perk_box.visible and game.perk_choices[1].visible and not game.perk_choices[2].visible and game.rules.wave_time == wave_time, "P shows 2 choices, and the game waits")
	game.perk_choices[0].pressed.emit()
	check(not game.perk_box.visible and game.rules.perks.total() == 1 and game.progress.saved_run["perks"]["taken"].size() == 1, "clicking one takes it and saves it")
	await press(KEY_P)
	check(game.perk_box.visible and game.perk_box.get_node("%Text").text.contains(str(game.rules.perks.next_wave)) and game.perk_box.size.y >= game.perk_box.get_child(1).get_child(0).size.y, "P again shows what you have, and when the next is due (%s, wave %d)" % [game.rules.perks.state["taken"].keys(), game.rules.perks.next_wave])
	await press(KEY_ESCAPE)
	check(not game.perk_box.visible and game.state == game.State.PLAYING, "Esc closes it")
	game.rules.perks.state["taken"] = {"speed": 1}
	for i in 12:
		game._change_speed(1)
	check(game.speed() == 6.0, "Top game speed lets it go up to ×6")
	game._give_up()
	check(game.speed() == 5.0, "for that run only")
	game.progress.labs["ban_perks"] = 1
	game._show_menu()
	game.menu.perks_button.pressed.emit()
	check(game.state == game.State.PERKS and game.perks_screen.visible, "the main menu opens the Perks screen")
	game.perks_screen._choose_list("banned")
	game.perks_screen.buttons["regen"].pressed.emit()
	for id: String in GameSettings.TOWER_PERKS:
		game.perks_screen.buttons[id].get_meta("about").call()
		check(game.tip_box.visible and game.tip_box.about.text.length() > 10 and not game.tip_box.about.text.contains("%s"), "%s has a description" % id)
	game.tip_box.close()
	check(game.progress.perk_plan["banned"] == ["regen"] and game.perks_screen.buttons["regen"].text.contains("Banned"), "clicking a perk bans it")
	await press(KEY_ESCAPE)
	check(game.state == game.State.MENU, "Esc goes back")
	game.progress.perk_plan["banned"].clear()
	game.progress.labs["unlock_perks"] = 0
	game.progress.labs["ban_perks"] = 0
	game.progress.bests[0] = best_before
	game.speed_index = 0
	game._show_workshop("attack")

	# Modules.
	var gems_kept: int = game.progress.gems
	game.progress.bests[1] = 0
	game.progress.modules = TowerModules.new()
	game.progress.modules.labs = game.progress.labs
	game.modules_screen.modules = game.progress.modules
	game._show_menu()
	check(game.nav_buttons["Modules"].get_meta("icon").kind == "lock", "the Modules tab has a padlock until they're open")
	game.nav_buttons["Modules"].pressed.emit()
	check(game.state == game.State.MODULES and game.modules_screen.locked_note.visible and not game.modules_screen.draw_one.is_visible_in_tree(), "and says how to open them")
	game._show_menu()
	game.progress.reach_wave(2, 90)
	game._refresh()
	check(game.nav_buttons["Modules"].get_meta("icon").kind == "module" and game.nav_dots["Modules"].visible, "then it has a dot for your free tickets")
	game.nav_buttons["Modules"].pressed.emit()
	var shelf: Control = game.modules_screen
	check(game.state == game.State.MODULES and shelf.visible and shelf.draw_one.is_visible_in_tree() and shelf.money["ticket"].text == "10", "it opens the Modules screen")
	shelf.draw_ten.pressed.emit()
	check(shelf.found_box.visible and game.progress.modules.items.size() == 10 and game.progress.modules.tickets == 0, "Draw 10 uses them")
	await press(KEY_ESCAPE)
	check(not shelf.found_box.visible and game.state == game.State.MODULES, "Esc closes the box first")
	var made: Dictionary = game.progress.modules.add("trophy_hunter")
	shelf._pick(made["uid"])
	for each: String in GameSettings.TOWER_MODULE_KINDS:
		shelf.slot_buttons[each].grab_focus()
		await press_pad(JOY_BUTTON_Y)
		check(game.tip_box.visible and game.tip_box.title.text == GameSettings.TOWER_MODULE_KINDS[each]["name"] and game.tip_box.facts.get_child_count() >= 2, "Y says what the %s slot does" % each)
		game.tip_box.close()
	var first_module: Button = shelf.list.get_child(0)
	first_module.grab_focus()
	await press(KEY_T)
	check(shelf.details_box.visible and shelf.about.text.contains("at level"), "T opens a module's details")
	shelf.close_box()
	await process_frame
	shelf.slot_buttons["cannon"].pressed.emit()
	shelf._pick(made["uid"])
	shelf.equip_button.pressed.emit()
	check(game.progress.modules.equipped["cannon"] == made["uid"], "Equip puts one in its slot")
	game.progress.modules.rerolls = 5000
	shelf._refresh_details()
	shelf.auto_tier.select(0)
	shelf.auto_button.pressed.emit()
	await wait_seconds(0.5)
	check(not shelf._auto and game.progress.modules.rerolls == 4990, "Auto stops as soon as it gets what you picked")
	shelf._choose_kind("cannon")
	var commons: int = game.progress.modules.items.filter(func(item: Dictionary) -> bool: return item["rarity"] == 0).size()
	shelf.shatter_commons.pressed.emit()
	check(shelf.ask_box.visible and game.progress.modules.items.filter(func(item: Dictionary) -> bool: return item["rarity"] == 0).size() == commons, "shattering asks first")
	shelf.ask_box.get_node("%GoAhead").pressed.emit()
	check(not game.progress.modules.items.any(func(item: Dictionary) -> bool: return item["rarity"] == 0), "then does it")
	game._start_run()
	check(game.rules.gear["special"].has("trophy_hunter"), "a run uses what's equipped")
	game._save_and_show_menu()
	game._show_modules()
	shelf._pick(made["uid"])
	shelf.equip_button.pressed.emit()
	check(game.progress.modules.equipped["cannon"] == made["uid"] and shelf.message.text != "", "and it can't be swapped during one")
	var kept := TowerProgress.new(prefs_node())
	check(kept.modules.equipped["cannon"] == made["uid"] and kept.modules.items.size() == game.progress.modules.items.size(), "modules are saved")
	game._continue_run()
	game._give_up()
	game.progress.modules = TowerModules.new()
	game.progress.modules.labs = game.progress.labs
	shelf.modules = game.progress.modules
	game.progress.bests[1] = 0
	game.progress.gems = gems_kept
	game._show_workshop("attack")

	# Unlock buttons and the Ultimate tab.
	game.progress.coins = 50
	game.tab_buttons["attack"].pressed.emit()
	check(not game.upgrade_buttons[4].visible and game.unlock_button.visible, "Range is hidden behind an unlock button")
	game.unlock_button.pressed.emit()
	await process_frame
	check(game.upgrade_buttons[4].visible and game.progress.coins == 0 and game.progress.is_open("range"), "which opens it for 50 coins")
	game.progress.stones = 4
	game.progress.weapon_choices.assign(["arc", "aegis", "well"])
	game.tab_buttons["ultimate"].pressed.emit()
	game.unlock_button.pressed.emit()
	await process_frame
	check(game.weapon_box.visible and game.weapon_buttons[1].text.contains("Aegis"), "the Ultimate tab offers three weapons")
	game.weapon_buttons[1].pressed.emit()
	check(game.weapon_box.visible and game.progress.ultimates.is_empty(), "4 stones aren't enough")
	await press(KEY_ESCAPE)
	check(not game.weapon_box.visible and game.state == game.State.WORKSHOP, "Esc closes the choice")
	game.progress.stones = 5
	game.unlock_button.pressed.emit()
	game.weapon_buttons[1].pressed.emit()
	await process_frame
	check(game.progress.ultimates.has("aegis") and not game.weapon_box.visible and game.weapon_rows["aegis"]["card"].is_visible_in_tree() and game.weapon_rows["aegis"]["cells"].size() == 3 and not game.weapon_rows["arc"]["card"].visible, "buying one shows it with its 3 upgrades")
	game.progress.stones = GameSettings.tower_ultimate_cost("aegis", "block", 0)
	await press(KEY_1)
	check(game.progress.ultimates["aegis"]["block"] == 1 and game.progress.stones == 0, "and 1 buys the first of them")

	# The Lab and Cards screens.
	game.progress.coins = 100
	await press(KEY_ESCAPE)
	game.nav_buttons["Lab"].pressed.emit()
	var lab: Control = game.lab_screen
	var workshop_level: int = game.progress.workshop["damage"]
	lab.buttons["damage"].pressed.emit()
	game.tip_box.action_button.pressed.emit()
	check(game.tip_box.visible and game.tip_box.note.text.begins_with("Reach wave 30"), "and the box says why you can't start")
	game.tip_box.close()
	check(game.state == game.State.LAB and lab.visible and game.progress.research.is_empty() and lab.message.text.begins_with("Reach wave 30"), "the Lab stays shut until you reach wave 30")
	game.progress.reach_wave(1, 30)
	lab.labs[0]["start"].pressed.emit()
	check(lab.list_box.visible and lab.buttons["damage"].is_visible_in_tree(), "pressing an empty lab lists the research")
	await press(KEY_ESCAPE)
	check(not lab.list_box.visible and game.state == game.State.LAB, "Esc closes the list first")
	lab.labs[0]["start"].pressed.emit()
	lab.buttons["damage"].pressed.emit()
	check(tip.visible and tip.title.text == "Damage Lv.1" and tip.change.text == "×1.00 » ×1.02" and tip.price.text == "30" and tip.time.text == "0:15" and game.progress.research.is_empty(), "pressing some says what it does, its price and its time (%s, %s, %s)" % [tip.title.text, tip.change.text, tip.time.text])
	tip.cancel_button.pressed.emit()
	check(not tip.visible and lab.list_box.visible and game.progress.research.is_empty(), "Cancel starts nothing")
	lab.buttons["damage"].pressed.emit()
	tip.action_button.pressed.emit()
	check(not lab.list_box.visible, "Research starts it and closes the list")
	check(game.progress.is_researching("damage") and lab.labs[0]["title"].text == "Damage Lv.1" and lab.labs[0]["rush"].is_visible_in_tree() and lab.labs[1]["unlock"].is_visible_in_tree() and not lab.labs[2]["card"].visible, "clicking research starts it in lab 1, and lab 2 can be unlocked")
	game.progress.gems = 1
	lab.labs[0]["rush"].pressed.emit()
	check(game.progress.labs["damage"] == 1 and game.progress.gems == 0 and game.banner.text == "Research done: Damage", "Rush finishes it for gems, and says so")
	check(lab.buttons["health"].visible and lab.buttons.keys().all(func(id: String) -> bool: return lab.buttons[id].visible == game.progress.research_open(id)) and not lab.buttons["lab_speed"].visible \
		and not lab.headings["modules"].visible and lab.more_label.visible, "research that isn't open yet is hidden, headings and all")
	game.progress.labs["health"] = GameSettings.TOWER_LABS["health"]["max"]
	lab.refresh()
	check(lab.buttons["health"].visible, "finished research shows")
	lab.hide_button.pressed.emit()
	check(not lab.buttons["health"].visible and lab.buttons["damage"].visible and lab.hide_button.get_meta("icon").kind == "box_on", "until you press Hide maxed")
	check(TowerProgress.new(prefs_node()).hide_maxed, "which is remembered")
	game._show_workshop("attack")
	var listed: Array = game.tab_items()
	game.progress.workshop[listed[0]] = GameSettings.TOWER_UPGRADES[listed[0]]["max"]
	var level_before: int = game.progress.workshop[listed[1]]
	game._refresh()
	check(game.tab_items() == listed.slice(1), "it hides upgrades at their top level in the Workshop")
	game.rules.bought[listed[1]] = GameSettings.TOWER_UPGRADES[listed[1]]["max"]
	check(game.tab_items() == listed.slice(2), "and ones that a run has brought to the top")
	for id: String in listed:
		game.progress.workshop[id] = GameSettings.TOWER_UPGRADES[id]["max"]
	game.upgrade_buttons[0].grab_focus()
	game._refresh()
	check(game.tab_items().is_empty() and game.slot_label.text.begins_with("Everything") and game.hide_button.has_focus(), "with nothing left it says so")
	await press(KEY_H)
	check(not game.progress.hide_maxed and game.tab_items() == listed and game.upgrade_buttons[0].visible, "H brings them back")
	for id: String in listed:
		game.progress.workshop[id] = 0
	game.progress.workshop[listed[0]] = workshop_level
	game.progress.workshop[listed[1]] = level_before
	game._empty_field()
	game.progress.labs["health"] = 0
	game._show_lab()
	game.progress.reach_wave(2, 30)
	game.progress.labs["range"] = 5
	lab._look("range")
	check(game.tip_box.adjust_row.visible and game.tip_box.adjust_text.text == "In use: Lv.5 (×1.10)", "Range research has - and + (%s)" % game.tip_box.adjust_text.text)
	game.tip_box.less.pressed.emit()
	check(game.progress.used_level("range") == 4 and game.tip_box.adjust_text.text == "In use: Lv.4 (×1.08)", "- uses one level less")
	game.progress.saved_run = {"wave": 3}
	game.tip_box.more.pressed.emit()
	check(game.progress.used_level("range") == 4, "but not with a run going")
	game.progress.saved_run = {}
	game.tip_box.more.pressed.emit()
	check(game.progress.used_level("range") == 5, "+ goes back up")
	game.tip_box.close()
	game.progress.labs["range"] = 0
	lab.buttons["health"].pressed.emit()
	game.tip_box.action_button.pressed.emit()
	game.progress.research[0]["finish"] = 0.0
	await process_frame
	await process_frame
	check(game.progress.labs["health"] == 1 and lab.labs[0]["start"].visible and not lab.labs[0]["running"].visible, "research that's due finishes by itself")
	await press(KEY_ESCAPE)
	check(game.state == game.State.MENU, "Esc goes back to the main menu")
	game.nav_buttons["Cards"].pressed.emit()
	var cards: Control = game.cards_screen
	game.progress.gems = 20
	cards.refresh()
	cards.buy_one.pressed.emit()
	check(game.state == game.State.CARDS and game.progress.gems == 0 and game.progress.copies.values().max() == 1, "20 gems buy a card on the Cards screen")
	game.progress.equipped.clear()
	game.progress.copies["spyglass"] = 1
	cards.refresh()
	cards.inventory["spyglass"].pressed.emit()
	check(cards.card_box.visible and cards.card_levels.get_child(0).get_child(1).text == "×1.15" and cards.equip_button.text == "Equip", "pressing a card shows what it does at each level")
	cards.equip_button.pressed.emit()
	check(not cards.card_box.visible, "and Equip closes the box")
	cards.info_button.pressed.emit()
	check(cards.chances_box.visible and cards.chances_list.get_child_count() > 20, "the i button lists the chance of each card")
	await press(KEY_ESCAPE)
	check(not cards.chances_box.visible and game.state == game.State.CARDS, "Esc closes it")
	check(game.progress.equipped == ["spyglass"] and not cards.preset_row.visible, "clicking a card equips it, and presets stay hidden until researched")
	game.progress.labs["presets"] = 1
	cards.refresh()
	cards.preset_row.get_child(1).pressed.emit()
	check(cards.preset_row.visible and game.progress.equipped.is_empty(), "Set 2 starts empty")
	cards.preset_row.get_child(0).pressed.emit()
	check(game.progress.equipped == ["spyglass"], "and Set 1 is still there")
	var set_button: Button = cards.preset_row.get_child(1)
	set_button.button_down.emit()
	await wait_seconds(0.8)
	check(cards.rename_box.visible, "holding a set's button lets you rename it")
	cards.rename_field.text = "Coins"
	await press(KEY_ENTER)
	check(not cards.rename_box.visible and set_button.text == "Coins" and game.progress.preset == 0, "and Enter saves the name")
	set_button.button_down.emit()
	await wait_seconds(0.8)
	await press(KEY_ESCAPE)
	check(not cards.rename_box.visible and game.state == game.State.CARDS, "Esc closes it")
	game.progress.card_slots = 22
	cards.refresh()
	await process_frame
	check(cards.active_list.size.x <= TowerUI.INSIDE + 1 and cards.active_cards[21].visible and cards.active_row.size.x > cards.active_list.size.x, "all 22 slots are there, in a row that scrolls sideways")
	game.progress.card_slots = 1
	cards.refresh()

	# Leaving a run and carrying it on.
	await press(KEY_ESCAPE)
	game.progress.labs["round_stats"] = 1
	game.nav_buttons["Workshop"].pressed.emit()
	game.start_button.pressed.emit()
	check(game.rules.cards.has("spyglass"), "a run starts with the equipped cards")
	game.rules.wave = 10
	var boss: Dictionary = game.rules.spawn("boss", game.rules.centre() + Vector2(60, 0))
	boss["health"] = 0.1
	var gems_before: int = game.progress.gems
	await wait_seconds(0.5)
	check(game.progress.gems == gems_before + GameSettings.TOWER_BOSS_GEMS, "beating an Overlord drops gems")
	game.rules._begin_wave(23)
	game.rules.cash = 777.0
	var coins_now: int = game.progress.coins + floori(game.rules.coins_earned) - game._banked
	await press(KEY_ESCAPE)
	game.pause_box.get_node("%Workshop").pressed.emit()
	check(game.state == game.State.WORKSHOP and game.continue_button.visible and game.continue_button.text == "Continue run (wave 23)", "Workshop on the pause box saves the run")
	game.start_button.pressed.emit()
	check(game.new_run_box.visible and game.state == game.State.WORKSHOP, "New run asks before ending a saved run")
	await press(KEY_ESCAPE)
	check(not game.new_run_box.visible and game.state == game.State.WORKSHOP and not game.progress.saved_run.is_empty(), "Esc keeps the saved run")
	game.continue_button.pressed.emit()
	check(game.state == game.State.PLAYING and game.rules.wave == 23 and floori(game.rules.cash) == 777, "Continue run carries on")
	check(game.progress.coins == coins_now, "and its coins aren't counted twice")

	# Closing the game in the middle of a run, then opening it again.
	game.rules.coins_earned += 5.0
	current_scene = null
	game.queue_free()
	await process_frame
	await process_frame
	prefs.load_settings()
	check(prefs.get_value(GameSettings.TOWER_COINS_KEY, 0) == coins_now + 5, "leaving in the middle of a run keeps its coins")
	game = load("res://scenes/tower.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	check(game.continue_button.visible and game.progress.saved_run["wave"] == 23, "and the run is there when the game opens again")
	game.start_button.pressed.emit()
	game.new_run_box.get_node("%StartNewRun").pressed.emit()
	check(game.state == game.State.PLAYING and game.rules.wave == 1 and game.progress.saved_run["wave"] == 1, "Start new run replaces it")
	game.rules.health = -1.0
	await wait_seconds(1.3)
	check(game.over_text.text.contains("Damage dealt") and game.progress.history[0]["wave"] == 1, "More round stats adds to the end of a run, and to the history")
	game._show_menu()
	check(game.menu.history_button.visible, "which the main menu can show")
	game.menu.history_button.pressed.emit()
	await press(KEY_ESCAPE)
	check(not game.menu.history_box.visible and game.state == game.State.MENU, "and Esc closes")
	# A controller can reach the tabs along the bottom and open each one.
	game._show_menu()
	await process_frame
	for i in 12:
		if game.nav.is_ancestor_of(root.gui_get_focus_owner()):
			break
		await press_pad(JOY_BUTTON_DPAD_DOWN)
	check(game.nav.is_ancestor_of(root.gui_get_focus_owner()), "the d-pad gets from Battle to the tabs along the bottom")
	for i in 6:
		if game.nav_buttons["Store"].has_focus():
			break
		await press_pad(JOY_BUTTON_DPAD_RIGHT)
	check(game.nav_buttons["Store"].has_focus(), "and along them")
	await press_pad(JOY_BUTTON_A)
	check(game.state == game.State.STORE, "and A opens one")
	current_scene = null
	game.queue_free()
	await process_frame
	await process_frame
	check(root.content_scale_size == GameSettings.WINDOW_SIZE, "leaving puts the window back for the other games")


# --- Box 5 on the start menu ---

func _start_menu_checks() -> void:
	var menu: Control = load("res://scenes/start_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	var grid: GridContainer = menu.get_node("Grid")
	var box: Button = grid.get_child(4)
	check(not box.disabled and box.tooltip_text == "Play The Tower", "box 5 on the start menu is The Tower, and unlocked")
	check(range(5, 9).all(func(i: int) -> bool: return grid.get_child(i).disabled), "boxes 6 to 9 are still locked")
	menu.queue_free()
	await process_frame
