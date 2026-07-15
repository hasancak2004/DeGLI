# I2S DRIVER for ADAU-1761


## Testbench and Simulation Results


### Serial to Parallel
16 clock cycles of Din is collected at FIFO and then released as rx_data in parallel. The data has been released after first 16 data bits, without waiting padding 0's.  
<img width="1590" height="660" alt="image" src="https://github.com/user-attachments/assets/a8a4f81e-f611-481d-8a1a-307fb003b0f7" />  
The Din Value has captured every rising edge of the bclk(3.07 MHz ~ 326ns). The rx_data output is delivered after 5705ns;  
5705ns = 489ns ($1^{st}$ rising edge) + $15 * 326 $(15 full cc's) + 326ns (next rising edge to send the data)

rx_parallel_valid becomes 1 at 5379, however the register on the FIFO sees this at the next rising edge at 5705ns.
