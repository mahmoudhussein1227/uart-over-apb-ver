`ifndef UART_TYPES_SV
    `define UART_TYPES_SV

    // apb_types
    typedef logic[`APB_DATA_W - 1 : 0] apb_data_t;
    typedef logic[`APB_ADDR_W - 1 : 0] apb_addr_t;
    typedef logic [(`APB_DATA_W/8)-1:0] apb_strobe_t;
    typedef enum logic {APB_READ = 0 , APB_WRITE } apb_access_dir_e;
    typedef enum logic {APB_OK = 0 , APB_ERR } apb_response_e;

    // core types
    
`endif