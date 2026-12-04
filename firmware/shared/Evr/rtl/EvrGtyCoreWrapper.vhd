library ieee;
use ieee.std_logic_1164.all;

library surf;
use surf.StdRtlPkg.all;
use surf.AxiLitePkg.all;

entity EvrGtyCoreWrapper is

    generic (
        TPD_G            : time    := 1 ns;
        RX_LANE_IDX_G    : integer := 0;
        TX_LANE_IDX_G    : integer := 0;
        AXIL_BASE_ADDR_G : slv(31 downto 0));
    port (
        stableClk : in  sl;
        stableRst : in  sl;
        qpll1Lock : out sl;

        -- GTY FPGA IO
        gtRefClk : in  sl;  -- Use Dedicated clock pin for transceiver
        gtRxP    : in  slv(3 downto 0);
        gtRxN    : in  slv(3 downto 0);
        gtTxP    : out slv(3 downto 0);
        gtTxN    : out slv(3 downto 0);

        gtPowerGood : out sl;

        -- Rx ports
        rxResetDatapath : in  sl;
        rxResetUsrClk   : in  sl;
        rxUsrClk        : out sl;
        rxUsrClkActive  : out sl;
        rxUsrClkSrcClk  : out sl;
        rxResetDone     : out sl;
        rxData          : out slv(15 downto 0);
        rxDataK         : out slv(1 downto 0);
        rxDispErr       : out slv(1 downto 0);
        rxDecErr        : out slv(1 downto 0);
        rxPolarity      : in  sl;
        rx8b10bEn       : in  sl := '1';  -- High to enable 8b10b decoding, may disable for testing
        rxCommaDetEn    : in  sl := '1';
        rxMCommaAlignEn : in  sl := '1';  -- Minus comma alignemnt enable
        rxPCommaAlignEn : in  sl := '1';  -- Plus comma alignemnt enable
        rxCdrStable     : out sl;

        rxByteIsAligned : out sl;
        rxByteRealign   : out sl;
        rxCommaDet      : out sl;
        rxPmaResetDone  : out sl;

        -- Tx Ports
        txResetDatapath : in  sl;
        txResetUsrClk   : in  sl;
        txUsrClk        : out sl;
        txUsrClkActive  : out sl;
        txUsrClkSrcClk  : out sl;
        txResetDone     : out sl;
        txData          : in  slv(15 downto 0);
        txDataK         : in  slv(1 downto 0);
        txPolarity      : in  sl;
        tx8b10bEn       : in  sl := '1';  -- High to enable 8b10b decoding, may disable for testing
        txPmaResetDone  : out sl;
        -- txPrgDivResetDone : out sl;

        -- Loopback mode for testing, see UG578
        -- Wont work with separate lanes I think...
        -- loopback : in slv(2 downto 0);

        -- AXI-Lite DRP interface
        axilClk         : in  sl                     := '0';
        axilRst         : in  sl                     := '0';
        axilReadMaster  : in  AxiLiteReadMasterType  := AXI_LITE_READ_MASTER_INIT_C;
        axilReadSlave   : out AxiLiteReadSlaveType;
        axilWriteMaster : in  AxiLiteWriteMasterType := AXI_LITE_WRITE_MASTER_INIT_C;
        axilWriteSlave  : out AxiLiteWriteSlaveType
        );

end entity EvrGtyCoreWrapper;

architecture mapping of EvrGtyCoreWrapper is

    component EvrGtyCore
        port (
            gtwiz_userclk_tx_reset_in          : in  std_logic_vector(0 downto 0);
            gtwiz_userclk_tx_srcclk_out        : out std_logic_vector(0 downto 0);
            gtwiz_userclk_tx_usrclk_out        : out std_logic_vector(0 downto 0);
            gtwiz_userclk_tx_usrclk2_out       : out std_logic_vector(0 downto 0);
            gtwiz_userclk_tx_active_out        : out std_logic_vector(0 downto 0);
            gtwiz_userclk_rx_reset_in          : in  std_logic_vector(0 downto 0);
            gtwiz_userclk_rx_srcclk_out        : out std_logic_vector(0 downto 0);
            gtwiz_userclk_rx_usrclk_out        : out std_logic_vector(0 downto 0);
            gtwiz_userclk_rx_usrclk2_out       : out std_logic_vector(0 downto 0);
            gtwiz_userclk_rx_active_out        : out std_logic_vector(0 downto 0);
            gtwiz_reset_clk_freerun_in         : in  std_logic_vector(0 downto 0);
            gtwiz_reset_all_in                 : in  std_logic_vector(0 downto 0);
            gtwiz_reset_tx_pll_and_datapath_in : in  std_logic_vector(0 downto 0);
            gtwiz_reset_tx_datapath_in         : in  std_logic_vector(0 downto 0);
            gtwiz_reset_rx_pll_and_datapath_in : in  std_logic_vector(0 downto 0);
            gtwiz_reset_rx_datapath_in         : in  std_logic_vector(0 downto 0);
            gtwiz_reset_rx_cdr_stable_out      : out std_logic_vector(0 downto 0);
            gtwiz_reset_tx_done_out            : out std_logic_vector(0 downto 0);
            gtwiz_reset_rx_done_out            : out std_logic_vector(0 downto 0);
            gtwiz_userdata_tx_in               : in  std_logic_vector(63 downto 0);
            gtwiz_userdata_rx_out              : out std_logic_vector(63 downto 0);
            gtrefclk01_in                      : in  std_logic_vector(0 downto 0);
            drprdy_common_out                  : out std_logic_vector(0 downto 0);
            qpll0lock_out                      : out std_logic_vector(0 downto 0);
            qpll1lock_out                      : out std_logic_vector(0 downto 0);
            qpll1outclk_out                    : out std_logic_vector(0 downto 0);
            qpll1outrefclk_out                 : out std_logic_vector(0 downto 0);
            drpaddr_in                         : in  std_logic_vector(39 downto 0);
            drpclk_in                          : in  std_logic_vector(3 downto 0);
            drpdi_in                           : in  std_logic_vector(63 downto 0);
            drpen_in                           : in  std_logic_vector(3 downto 0);
            drpwe_in                           : in  std_logic_vector(3 downto 0);
            gtyrxn_in                          : in  std_logic_vector(3 downto 0);
            gtyrxp_in                          : in  std_logic_vector(3 downto 0);
            loopback_in                        : in  std_logic_vector(11 downto 0);
            rx8b10ben_in                       : in  std_logic_vector(3 downto 0);
            rxcommadeten_in                    : in  std_logic_vector(3 downto 0);
            rxmcommaalignen_in                 : in  std_logic_vector(3 downto 0);
            rxpcommaalignen_in                 : in  std_logic_vector(3 downto 0);
            rxpolarity_in                      : in  std_logic_vector(3 downto 0);
            tx8b10ben_in                       : in  std_logic_vector(3 downto 0);
            txctrl0_in                         : in  std_logic_vector(63 downto 0);
            txctrl1_in                         : in  std_logic_vector(63 downto 0);
            txctrl2_in                         : in  std_logic_vector(31 downto 0);
            txpolarity_in                      : in  std_logic_vector(3 downto 0);
            cplllock_out                       : out std_logic_vector(3 downto 0);
            dmonitorout_out                    : out std_logic_vector(63 downto 0);
            drpdo_out                          : out std_logic_vector(63 downto 0);
            drprdy_out                         : out std_logic_vector(3 downto 0);
            gtpowergood_out                    : out std_logic_vector(3 downto 0);
            gtytxn_out                         : out std_logic_vector(3 downto 0);
            gtytxp_out                         : out std_logic_vector(3 downto 0);
            rxbufstatus_out                    : out std_logic_vector(11 downto 0);
            rxbyteisaligned_out                : out std_logic_vector(3 downto 0);
            rxbyterealign_out                  : out std_logic_vector(3 downto 0);
            rxcommadet_out                     : out std_logic_vector(3 downto 0);
            rxctrl0_out                        : out std_logic_vector(63 downto 0);
            rxctrl1_out                        : out std_logic_vector(63 downto 0);
            rxctrl2_out                        : out std_logic_vector(31 downto 0);
            rxctrl3_out                        : out std_logic_vector(31 downto 0);
            rxdlysresetdone_out                : out std_logic_vector(3 downto 0);
            rxphaligndone_out                  : out std_logic_vector(3 downto 0);
            rxpmaresetdone_out                 : out std_logic_vector(3 downto 0);
            rxprbserr_out                      : out std_logic_vector(3 downto 0);
            rxresetdone_out                    : out std_logic_vector(3 downto 0);
            rxsyncdone_out                     : out std_logic_vector(3 downto 0);
            txbufstatus_out                    : out std_logic_vector(7 downto 0);
            txdlysresetdone_out                : out std_logic_vector(3 downto 0);
            txphaligndone_out                  : out std_logic_vector(3 downto 0);
            txphinitdone_out                   : out std_logic_vector(3 downto 0);
            txpmaresetdone_out                 : out std_logic_vector(3 downto 0);
            txresetdone_out                    : out std_logic_vector(3 downto 0));
    end component;

    constant N_LANES_C : natural := 4;

    -- DRP signals
    signal drpAddr : slv(10 * N_LANES_C-1 downto 0);
    signal drpDi   : slv(16 * N_LANES_C-1 downto 0);
    signal drpDo   : slv(16 * N_LANES_C-1 downto 0);
    signal drpEn   : slv(N_LANES_C-1 downto 0);
    signal drpWe   : slv(N_LANES_C-1 downto 0);
    signal drpRdy  : slv(N_LANES_C-1 downto 0);

    -- 10 bit address DRP translated to AXI-Lite requires 12 bit AXI-Lite address,
    -- thus set addrBits to 12. We have at most two DRP interfaces so one bit is
    -- sufficient to set the subspace, thus set baseBot to 12+1=13.
    constant AXIL_CONFIG_C : AxiLiteCrossbarMasterConfigArray(1 downto 0) := genAxiLiteConfig(2, AXIL_BASE_ADDR_G, 13, 12);

    signal axilReadMasters  : AxiLiteReadMasterArray(1 downto 0);
    signal axilReadSlaves   : AxiLiteReadSlaveArray(1 downto 0)  := (others => AXI_LITE_READ_SLAVE_EMPTY_DECERR_C);
    signal axilWriteMasters : AxiLiteWriteMasterArray(1 downto 0);
    signal axilWriteSlaves  : AxiLiteWriteSlaveArray(1 downto 0) := (others => AXI_LITE_WRITE_SLAVE_EMPTY_DECERR_C);

    signal dummy0_6  : slv(5 downto 0);
    signal dummy1_14 : slv(13 downto 0);
    signal dummy2_14 : slv(13 downto 0);

    signal gtwiz_userdata_tx_in_all  : slv(63 downto 0) := (others => '0');
    signal gtwiz_userdata_rx_out_all : slv(63 downto 0) := (others => '0');
    signal gtyrxn_in_all             : slv(3 downto 0)  := (others => '0');
    signal gtyrxp_in_all             : slv(3 downto 0)  := (others => '0');
    signal loopback_in_all           : slv(11 downto 0) := (others => '0');
    signal rx8b10ben_in_all          : slv(3 downto 0)  := (others => '0');
    signal rxcommadeten_in_all       : slv(3 downto 0)  := (others => '0');
    signal rxmcommaalignen_in_all    : slv(3 downto 0)  := (others => '0');
    signal rxpcommaalignen_in_all    : slv(3 downto 0)  := (others => '0');
    signal rxpolarity_in_all         : slv(3 downto 0)  := (others => '0');
    signal tx8b10ben_in_all          : slv(3 downto 0)  := (others => '0');
    signal txctrl0_in_all            : slv(63 downto 0) := (others => '0');
    signal txctrl1_in_all            : slv(63 downto 0) := (others => '0');
    signal txpolarity_in_all         : slv(3 downto 0)  := (others => '0');
    signal gtpowergood_out_all       : slv(3 downto 0)  := (others => '0');
    signal gtytxn_out_all            : slv(3 downto 0)  := (others => '0');
    signal gtytxp_out_all            : slv(3 downto 0)  := (others => '0');
    signal rxbyteisaligned_out_all   : slv(3 downto 0)  := (others => '0');
    signal rxbyterealign_out_all     : slv(3 downto 0)  := (others => '0');
    signal rxcommadet_out_all        : slv(3 downto 0)  := (others => '0');
    signal rxctrl0_out_all           : slv(63 downto 0) := (others => '0');
    signal rxctrl1_out_all           : slv(63 downto 0) := (others => '0');
    signal rxctrl3_out_all           : slv(31 downto 0) := (others => '0');
    signal rxpmaresetdone_out_all    : slv(3 downto 0)  := (others => '0');
    signal txpmaresetdone_out_all    : slv(3 downto 0)  := (others => '0');


    signal txctrl2_all : slv(31 downto 0);  -- Use signal to set unused lanes ctrl signals to 0

    signal gtPowerGoodRxInt : sl;
    signal gtPowerGoodTxInt : sl;


    --------------------
    -- ILA Debug Signals
    --------------------

    -- attribute mark_debug : string;
    --
    -- -- RX: Transceiver and reset status
    -- signal dbg_qpll1_lock         : sl;
    -- signal dbg_gt_power_good      : sl;
    -- signal dbg_gt_power_good_rx   : sl;
    -- signal dbg_gt_power_good_tx   : sl;
    -- signal dbg_rx_cdr_stable      : sl;
    -- signal dbg_rx_reset_done      : sl;
    -- signal dbg_rx_pma_reset_done  : sl;
    -- signal dbg_rx_usr_clk_active  : sl;
    -- -- RX: Alignment and comma detection
    -- signal dbg_rx_byte_is_aligned : sl;
    -- signal dbg_rx_byte_realign    : sl;
    -- signal dbg_rx_comma_det       : sl;
    -- -- RX: Decoder status
    -- signal dbg_rx_disp_err        : slv(1 downto 0);
    -- signal dbg_rx_dec_err         : slv(1 downto 0);
    -- signal dbg_rx_data_k          : slv(1 downto 0);
    -- -- RX: Actual received data
    -- signal dbg_rx_data            : slv(15 downto 0);
    -- -- RX: Raw decoder/control information for selected lane
    -- signal dbg_rx_ctrl0           : slv(15 downto 0);
    -- signal dbg_rx_ctrl1           : slv(15 downto 0);
    -- signal dbg_rx_ctrl3           : slv(7 downto 0);
    -- -- RX: Configuration inputs
    -- signal dbg_rx_reset_datapath  : sl;
    -- signal dbg_rx_reset_usr_clk   : sl;
    -- signal dbg_rx_8b10b_en        : sl;
    -- signal dbg_rx_comma_det_en    : sl;
    -- signal dbg_rx_mcomma_align_en : sl;
    -- signal dbg_rx_pcomma_align_en : sl;
    -- signal dbg_rx_polarity        : sl;
    -- -- TX: Transceiver and reset status
    -- signal dbg_tx_reset_done      : sl;
    -- signal dbg_tx_pma_reset_done  : sl;
    -- signal dbg_tx_usr_clk_active  : sl;
    -- signal dbg_tx_power_good      : sl;
    -- -- TX: Configuration inputs
    -- signal dbg_tx_reset_datapath  : sl;
    -- signal dbg_tx_reset_usr_clk   : sl;
    -- signal dbg_tx_8b10b_en        : sl;
    -- signal dbg_tx_polarity        : sl;
    --
    -- attribute mark_debug of dbg_qpll1_lock         : signal is "true";
    -- attribute mark_debug of dbg_gt_power_good      : signal is "true";
    -- attribute mark_debug of dbg_gt_power_good_rx   : signal is "true";
    -- attribute mark_debug of dbg_gt_power_good_tx   : signal is "true";
    -- attribute mark_debug of dbg_rx_cdr_stable      : signal is "true";
    -- attribute mark_debug of dbg_rx_reset_done      : signal is "true";
    -- attribute mark_debug of dbg_rx_pma_reset_done  : signal is "true";
    -- attribute mark_debug of dbg_rx_usr_clk_active  : signal is "true";
    -- attribute mark_debug of dbg_rx_byte_is_aligned : signal is "true";
    -- attribute mark_debug of dbg_rx_byte_realign    : signal is "true";
    -- attribute mark_debug of dbg_rx_comma_det       : signal is "true";
    -- attribute mark_debug of dbg_rx_disp_err        : signal is "true";
    -- attribute mark_debug of dbg_rx_dec_err         : signal is "true";
    -- attribute mark_debug of dbg_rx_data_k          : signal is "true";
    -- attribute mark_debug of dbg_rx_data            : signal is "true";
    -- attribute mark_debug of dbg_rx_ctrl0           : signal is "true";
    -- attribute mark_debug of dbg_rx_ctrl1           : signal is "true";
    -- attribute mark_debug of dbg_rx_ctrl3           : signal is "true";
    -- attribute mark_debug of dbg_rx_reset_datapath  : signal is "true";
    -- attribute mark_debug of dbg_rx_reset_usr_clk   : signal is "true";
    -- attribute mark_debug of dbg_rx_8b10b_en        : signal is "true";
    -- attribute mark_debug of dbg_rx_comma_det_en    : signal is "true";
    -- attribute mark_debug of dbg_rx_mcomma_align_en : signal is "true";
    -- attribute mark_debug of dbg_rx_pcomma_align_en : signal is "true";
    -- attribute mark_debug of dbg_rx_polarity        : signal is "true";
    -- attribute mark_debug of dbg_tx_reset_done      : signal is "true";
    -- attribute mark_debug of dbg_tx_pma_reset_done  : signal is "true";
    -- attribute mark_debug of dbg_tx_usr_clk_active  : signal is "true";
    -- attribute mark_debug of dbg_tx_power_good      : signal is "true";
    -- attribute mark_debug of dbg_tx_reset_datapath  : signal is "true";
    -- attribute mark_debug of dbg_tx_reset_usr_clk   : signal is "true";
    -- attribute mark_debug of dbg_tx_8b10b_en        : signal is "true";
    -- attribute mark_debug of dbg_tx_polarity        : signal is "true";

    signal qpll1LockInt       : sl;
    signal gtPowerGoodInt     : sl;
    signal rxCdrStableInt     : sl;
    signal rxResetDoneInt     : sl;
    signal rxPmaResetDoneInt  : sl;
    signal rxUsrClkActiveInt  : sl;
    signal rxByteIsAlignedInt : sl;
    signal rxByteRealignInt   : sl;
    signal rxCommaDetInt      : sl;
    signal rxDispErrInt       : slv(1 downto 0);
    signal rxDecErrInt        : slv(1 downto 0);
    signal rxDataKInt         : slv(1 downto 0);
    signal rxDataInt          : slv(15 downto 0);
    signal txResetDoneInt     : sl;
    signal txPmaResetDoneInt  : sl;
    signal txUsrClkActiveInt  : sl;

    -- attribute mark_debug of qpll1LockInt       : signal is "true";
    -- attribute mark_debug of gtPowerGoodInt     : signal is "true";
    -- attribute mark_debug of rxCdrStableInt     : signal is "true";
    -- attribute mark_debug of rxResetDoneInt     : signal is "true";
    -- attribute mark_debug of rxPmaResetDoneInt  : signal is "true";
    -- attribute mark_debug of rxUsrClkActiveInt  : signal is "true";
    -- attribute mark_debug of rxByteIsAlignedInt : signal is "true";
    -- attribute mark_debug of rxByteRealignInt   : signal is "true";
    -- attribute mark_debug of rxCommaDetInt      : signal is "true";
    -- attribute mark_debug of rxDispErrInt       : signal is "true";
    -- attribute mark_debug of rxDecErrInt        : signal is "true";
    -- attribute mark_debug of rxDataKInt         : signal is "true";
    -- attribute mark_debug of rxDataInt          : signal is "true";
    -- attribute mark_debug of txResetDoneInt     : signal is "true";
    -- attribute mark_debug of txPmaResetDoneInt  : signal is "true";
    -- attribute mark_debug of txUsrClkActiveInt  : signal is "true";

    -- signal dbg_drprdy_common_out   : slv(0 downto 0);
    -- signal dbg_qpll0lock_out       : slv(0 downto 0);
    -- signal dbg_cplllock_out        : slv(3 downto 0);
    -- signal dbg_dmonitorout_out     : slv(63 downto 0);
    -- signal dbg_rxbufstatus_out     : slv(11 downto 0);
    -- signal dbg_rxdlysresetdone_out : slv(3 downto 0);
    -- signal dbg_rxphaligndone_out   : slv(3 downto 0);
    -- signal dbg_rxprbserr_out       : slv(3 downto 0);
    -- signal dbg_rxresetdone_out     : slv(3 downto 0);
    -- signal dbg_rxsyncdone_out      : slv(3 downto 0);
    -- signal dbg_txbufstatus_out     : slv(7 downto 0);
    -- signal dbg_txdlysresetdone_out : slv(3 downto 0);
    -- signal dbg_txphaligndone_out   : slv(3 downto 0);
    -- signal dbg_txphinitdone_out    : slv(3 downto 0);
    -- signal dbg_txresetdone_out     : slv(3 downto 0);
    --
    -- attribute mark_debug of dbg_drprdy_common_out   : signal is "true";
    -- attribute mark_debug of dbg_qpll0lock_out       : signal is "true";
    -- attribute mark_debug of dbg_cplllock_out        : signal is "true";
    -- attribute mark_debug of dbg_dmonitorout_out     : signal is "true";
    -- attribute mark_debug of dbg_rxbufstatus_out     : signal is "true";
    -- attribute mark_debug of dbg_rxdlysresetdone_out : signal is "true";
    -- attribute mark_debug of dbg_rxphaligndone_out   : signal is "true";
    -- attribute mark_debug of dbg_rxprbserr_out       : signal is "true";
    -- attribute mark_debug of dbg_rxresetdone_out     : signal is "true";
    -- attribute mark_debug of dbg_rxsyncdone_out      : signal is "true";
    -- attribute mark_debug of dbg_txbufstatus_out     : signal is "true";
    -- attribute mark_debug of dbg_txdlysresetdone_out : signal is "true";
    -- attribute mark_debug of dbg_txphaligndone_out   : signal is "true";
    -- attribute mark_debug of dbg_txphinitdone_out    : signal is "true";
    -- attribute mark_debug of dbg_txresetdone_out     : signal is "true";


begin
    qpll1Lock       <= qpll1LockInt;
    gtPowerGood     <= gtPowerGoodInt;
    rxCdrStable     <= rxCdrStableInt;
    rxResetDone     <= rxResetDoneInt;
    rxPmaResetDone  <= rxPmaResetDoneInt;
    rxUsrClkActive  <= rxUsrClkActiveInt;
    rxByteIsAligned <= rxByteIsAlignedInt;
    rxByteRealign   <= rxByteRealignInt;
    rxCommaDet      <= rxCommaDetInt;
    rxDispErr       <= rxDispErrInt;
    rxDecErr        <= rxDecErrInt;
    rxDataK         <= rxDataKInt;
    rxData          <= rxDataInt;
    txResetDone     <= txResetDoneInt;
    txPmaResetDone  <= txPmaResetDoneInt;
    txUsrClkActive  <= txUsrClkActiveInt;

    ------------------------
    -- ILA Debug Assignments
    ------------------------

    -- -- General transceiver status
    -- dbg_qpll1_lock       <= qpll1LockInt;
    -- dbg_gt_power_good    <= gtPowerGoodInt;
    -- dbg_gt_power_good_rx <= gtPowerGoodRxInt;
    -- dbg_gt_power_good_tx <= gtPowerGoodTxInt;
    --
    -- -- RX reset and clock status
    -- dbg_rx_cdr_stable     <= rxCdrStableInt;
    -- dbg_rx_reset_done     <= rxResetDoneInt;
    -- dbg_rx_pma_reset_done <= rxPmaResetDoneInt;
    -- dbg_rx_usr_clk_active <= rxUsrClkActiveInt;
    --
    -- -- RX alignment status
    -- dbg_rx_byte_is_aligned <= rxByteIsAlignedInt;
    -- dbg_rx_byte_realign    <= rxByteRealignInt;
    -- dbg_rx_comma_det       <= rxCommaDetInt;
    --
    -- -- RX decoder status
    -- dbg_rx_disp_err <= rxDispErrInt;
    -- dbg_rx_dec_err  <= rxDecErrInt;
    -- dbg_rx_data_k   <= rxDataKInt;
    --
    -- -- RX data stream
    -- dbg_rx_data <= rxDataInt;
    --
    -- -- Raw RX decoder/control fields for selected lane
    -- dbg_rx_ctrl0 <= rxctrl0_out_all(
    --     15 + 16 * RX_LANE_IDX_G downto 16 * RX_LANE_IDX_G);
    --
    -- dbg_rx_ctrl1 <= rxctrl1_out_all(
    --     15 + 16 * RX_LANE_IDX_G downto 16 * RX_LANE_IDX_G);
    --
    -- dbg_rx_ctrl3 <= rxctrl3_out_all(
    --     7 + 8 * RX_LANE_IDX_G downto 8 * RX_LANE_IDX_G);
    --
    -- -- RX configuration
    -- dbg_rx_reset_datapath  <= rxResetDatapath;
    -- dbg_rx_reset_usr_clk   <= rxResetUsrClk;
    -- dbg_rx_8b10b_en        <= rx8b10bEn;
    -- dbg_rx_comma_det_en    <= rxCommaDetEn;
    -- dbg_rx_mcomma_align_en <= rxMCommaAlignEn;
    -- dbg_rx_pcomma_align_en <= rxPCommaAlignEn;
    -- dbg_rx_polarity        <= rxPolarity;
    --
    -- -- TX reset and clock status
    -- dbg_tx_reset_done     <= txResetDoneInt;
    -- dbg_tx_pma_reset_done <= txPmaResetDoneInt;
    -- dbg_tx_usr_clk_active <= txUsrClkActiveInt;
    -- dbg_tx_power_good     <= gtPowerGoodTxInt;
    --
    -- -- TX configuration
    -- dbg_tx_reset_datapath <= txResetDatapath;
    -- dbg_tx_reset_usr_clk  <= txResetUsrClk;
    -- dbg_tx_8b10b_en       <= tx8b10bEn;
    -- dbg_tx_polarity       <= txPolarity;

    U_EvrGtyCore : EvrGtyCore
        port map (
            gtwiz_userclk_tx_reset_in(0)   => txResetUsrClk,
            gtwiz_userclk_tx_active_out(0) => txUsrClkActiveInt,
            gtwiz_userclk_tx_srcclk_out(0) => txUsrClkSrcClk,
            gtwiz_userclk_rx_reset_in(0)   => rxResetUsrClk,
            gtwiz_userclk_rx_active_out(0) => rxUsrClkActiveInt,
            gtwiz_userclk_rx_srcclk_out(0) => rxUsrClkSrcClk,

            gtwiz_reset_clk_freerun_in(0) => stableClk,
            gtwiz_reset_all_in(0)         => stableRst,

            gtwiz_reset_tx_pll_and_datapath_in(0) => '0',
            gtwiz_reset_tx_datapath_in(0)         => txResetDatapath,
            gtwiz_reset_rx_pll_and_datapath_in(0) => '0',
            gtwiz_reset_rx_datapath_in(0)         => rxResetDatapath,
            gtwiz_reset_rx_cdr_stable_out(0)      => rxCdrStableInt,
            gtwiz_reset_tx_done_out(0)            => txResetDoneInt,
            gtwiz_reset_rx_done_out(0)            => rxResetDoneInt,

            gtwiz_userdata_tx_in  => gtwiz_userdata_tx_in_all,
            gtwiz_userdata_rx_out => gtwiz_userdata_rx_out_all,

            drpclk_in(0) => stableClk,
            drpclk_in(1) => stableClk,
            drpclk_in(2) => stableClk,
            drpclk_in(3) => stableClk,
            drpaddr_in   => drpAddr,
            drpdi_in     => drpDi,
            drpen_in     => drpEn,
            drpwe_in     => drpWe,
            drpdo_out    => drpDo,
            drprdy_out   => drpRdy,

            gtrefclk01_in(0)   => gtRefClk,
            qpll1lock_out(0)   => qpll1LockInt,
            qpll1outclk_out    => open,
            qpll1outrefclk_out => open,

            gtyrxn_in   => gtyrxn_in_all,
            gtyrxp_in   => gtyrxp_in_all,
            loopback_in => loopback_in_all,

            rx8b10ben_in       => rx8b10ben_in_all,
            rxcommadeten_in    => rxcommadeten_in_all,
            rxmcommaalignen_in => rxmcommaalignen_in_all,
            rxpcommaalignen_in => rxpcommaalignen_in_all,

            rxpolarity_in                   => rxpolarity_in_all,
            gtwiz_userclk_rx_usrclk_out(0)  => rxUsrClk,
            gtwiz_userclk_rx_usrclk2_out(0) => open,

            gtytxn_out => gtytxn_out_all,
            gtytxp_out => gtytxp_out_all,

            tx8b10ben_in => tx8b10ben_in_all,
            -- Only need lower 16 bits as user data width is set to 16 bit in the IP core anyways
            txctrl0_in   => txctrl0_in_all,
            txctrl1_in   => txctrl1_in_all,
            txctrl2_in   => txctrl2_all,

            txpolarity_in                   => txpolarity_in_all,
            -- Apparently usrclk2 is the one scaled to match the data width
            -- on the output interface. If we do not have a gearbox which
            -- changes the data width usrclk=usrclk2 so in any case it
            -- should be safer to use usrclk2 for the data interface.
            gtwiz_userclk_tx_usrclk_out(0)  => open,
            gtwiz_userclk_tx_usrclk2_out(0) => txUsrClk,

            rxctrl0_out => rxctrl0_out_all,
            rxctrl1_out => rxctrl1_out_all,
            rxctrl2_out => open,
            rxctrl3_out => rxctrl3_out_all,

            gtpowergood_out     => gtpowergood_out_all,
            rxbyteisaligned_out => rxbyteisaligned_out_all,
            rxbyterealign_out   => rxbyterealign_out_all,
            rxcommadet_out      => rxcommadet_out_all,
            rxpmaresetdone_out  => rxpmaresetdone_out_all,
            txpmaresetdone_out  => txpmaresetdone_out_all

            -- drprdy_common_out   => dbg_drprdy_common_out,
            -- qpll0lock_out       => dbg_qpll0lock_out,
            -- cplllock_out        => dbg_cplllock_out,
            -- dmonitorout_out     => dbg_dmonitorout_out,
            -- rxbufstatus_out     => dbg_rxbufstatus_out,
            -- rxdlysresetdone_out => dbg_rxdlysresetdone_out,
            -- rxphaligndone_out   => dbg_rxphaligndone_out,
            -- rxprbserr_out       => dbg_rxprbserr_out,
            -- rxresetdone_out     => dbg_rxresetdone_out,
            -- rxsyncdone_out      => dbg_rxsyncdone_out,
            -- txbufstatus_out     => dbg_txbufstatus_out,
            -- txdlysresetdone_out => dbg_txdlysresetdone_out,
            -- txphaligndone_out   => dbg_txphaligndone_out,
            -- txphinitdone_out    => dbg_txphinitdone_out,
            -- txresetdone_out     => dbg_txresetdone_out
            );

    -- Assign signals but only for the actually used lanes
    gtwiz_userdata_tx_in_all(15 + TX_LANE_IDX_G * 16 downto 0 + TX_LANE_IDX_G * 16) <= txData;

    rxDataInt <= gtwiz_userdata_rx_out_all(15 + RX_LANE_IDX_G * 16 downto 0 + RX_LANE_IDX_G * 16);

    -- Connect only the acutally used lane
    gtyrxn_in_all(RX_LANE_IDX_G) <= gtRxN(RX_LANE_IDX_G);
    gtyrxp_in_all(RX_LANE_IDX_G) <= gtRxP(RX_LANE_IDX_G);

    loopback_in_all <= (others => '0');  -- all zeros -> normal operation

    rx8b10ben_in_all(RX_LANE_IDX_G) <= rx8b10bEn;

    rxcommadeten_in_all(RX_LANE_IDX_G) <= rxCommaDetEn;

    rxmcommaalignen_in_all(RX_LANE_IDX_G) <= rxMCommaAlignEn;

    rxpcommaalignen_in_all(RX_LANE_IDX_G) <= rxPCommaAlignEn;

    rxpolarity_in_all(RX_LANE_IDX_G) <= rxPolarity;

    tx8b10ben_in_all(TX_LANE_IDX_G) <= tx8b10bEn;

    --- txctrl0_in_all <= (others => '0');  -- Unused

    --- txctrl1_in_all <= (others => '0');  -- Unused

    -- Assign K character flag to the correct part of the control register
    txctrl2_all(7 + 8*TX_LANE_IDX_G downto 8*TX_LANE_IDX_G) <= "000000" & txDataK;  -- TX K character flag (16 bit width -> 16/8 = 2 flags)

    txpolarity_in_all(TX_LANE_IDX_G) <= txPolarity;

    gtPowerGoodRxInt <= gtpowergood_out_all(RX_LANE_IDX_G);
    gtPowerGoodTxInt <= gtpowergood_out_all(TX_LANE_IDX_G);
    gtPowerGoodInt   <= gtPowerGoodRxInt and gtPowerGoodTxInt;

    -- Connect only the acutally used lane
    gtTxN(TX_LANE_IDX_G) <= gtytxn_out_all(TX_LANE_IDX_G);
    gtTxP(TX_LANE_IDX_G) <= gtytxp_out_all(TX_LANE_IDX_G);

    rxByteIsAlignedInt <= rxbyteisaligned_out_all(RX_LANE_IDX_G);

    rxByteRealignInt <= rxbyterealign_out_all(RX_LANE_IDX_G);

    rxCommaDetInt <= rxcommadet_out_all(RX_LANE_IDX_G);

    rxDataKInt <= rxctrl0_out_all(1 + 16 * RX_LANE_IDX_G downto 0 + 16 * RX_LANE_IDX_G);  -- RX K character flag (16 bit width -> 16/8 = 2 flags)
    dummy1_14  <= rxctrl0_out_all(15 + 16 * RX_LANE_IDX_G downto 2 + 16 * RX_LANE_IDX_G);

    rxDispErrInt <= rxctrl1_out_all(1 + 16 * RX_LANE_IDX_G downto 0 + 16 * RX_LANE_IDX_G);
    dummy2_14    <= rxctrl1_out_all(15 + 16 * RX_LANE_IDX_G downto 2 + 16 * RX_LANE_IDX_G);

    rxDecErrInt <= rxctrl3_out_all(1 + 8 * RX_LANE_IDX_G downto 0 + 8 * RX_LANE_IDX_G);
    dummy0_6    <= rxctrl3_out_all(7 + 8 * RX_LANE_IDX_G downto 2 + 8 * RX_LANE_IDX_G);

    rxPmaResetDoneInt <= rxpmaresetdone_out_all(RX_LANE_IDX_G);

    txPmaResetDoneInt <= txpmaresetdone_out_all(TX_LANE_IDX_G);


    -- Bridge DRP interfaces of selected lanes to AXI-Lite interface
    genAxiLiteToDrp_SameLane : if RX_LANE_IDX_G = TX_LANE_IDX_G generate
        -- Same lane used -> Map only one DRP interface of the used lane
        U_AxiLiteToDrp_RXTX : entity surf.AxiLiteToDrp
            generic map (
                TPD_G            => TPD_G,
                COMMON_CLK_G     => false,
                EN_ARBITRATION_G => false,
                ADDR_WIDTH_G     => 10,
                DATA_WIDTH_G     => 16)
            port map (
                axilClk         => axilClk,                -- [in]
                axilRst         => axilRst,                -- [in]
                axilReadMaster  => axilReadMaster,         -- [in]
                axilReadSlave   => axilReadSlave,          -- [out]
                axilWriteMaster => axilWriteMaster,        -- [in]
                axilWriteSlave  => axilWriteSlave,         -- [out]
                drpClk          => stableClk,              -- [in]
                drpRst          => stableRst,              -- [in]
                drpReq          => open,                   -- [out]
                -- Indices are the same so using either of RX/TX is fine
                drpRdy          => drpRdy(RX_LANE_IDX_G),  -- [in]
                drpEn           => drpEn(RX_LANE_IDX_G),   -- [out]
                drpWe           => drpWe(RX_LANE_IDX_G),   -- [out]
                drpUsrRst       => open,                   -- [out]
                drpAddr         => drpAddr(9 + 10 * RX_LANE_IDX_G downto 0 + 10 * RX_LANE_IDX_G),  -- [out]
                drpDi           => drpDi(15 + 16 * RX_LANE_IDX_G downto 0 + 16 * RX_LANE_IDX_G),  -- [out]
                drpDo           => drpDo(15 + 16 * RX_LANE_IDX_G downto 0 + 16 * RX_LANE_IDX_G));  -- [in]

    end generate genAxiLiteToDrp_SameLane;

    genAxiLiteToDrp_DiffLane : if RX_LANE_IDX_G /= TX_LANE_IDX_G generate
        -- Different lanes used -> Map DRP interfaces of both lanes
        U_AxiLiteToDrp_RX : entity surf.AxiLiteToDrp
            generic map (
                TPD_G            => TPD_G,
                COMMON_CLK_G     => false,
                EN_ARBITRATION_G => false,
                ADDR_WIDTH_G     => 10,
                DATA_WIDTH_G     => 16)
            port map (
                axilClk         => axilClk,                -- [in]
                axilRst         => axilRst,                -- [in]
                axilReadMaster  => axilReadMasters(0),     -- [in]
                axilReadSlave   => axilReadSlaves(0),      -- [out]
                axilWriteMaster => axilWriteMasters(0),    -- [in]
                axilWriteSlave  => axilWriteSlaves(0),     -- [out]
                drpClk          => stableClk,              -- [in]
                drpRst          => stableRst,              -- [in]
                drpReq          => open,                   -- [out]
                drpRdy          => drpRdy(RX_LANE_IDX_G),  -- [in]
                drpEn           => drpEn(RX_LANE_IDX_G),   -- [out]
                drpWe           => drpWe(RX_LANE_IDX_G),   -- [out]
                drpUsrRst       => open,                   -- [out]
                drpAddr         => drpAddr(9 + 10 * RX_LANE_IDX_G downto 0 + 10 * RX_LANE_IDX_G),  -- [out]
                drpDi           => drpDi(15 + 16 * RX_LANE_IDX_G downto 0 + 16 * RX_LANE_IDX_G),  -- [out]
                drpDo           => drpDo(15 + 16 * RX_LANE_IDX_G downto 0 + 16 * RX_LANE_IDX_G));  -- [in]

        U_AxiLiteToDrp_TX : entity surf.AxiLiteToDrp
            generic map (
                TPD_G            => TPD_G,
                COMMON_CLK_G     => false,
                EN_ARBITRATION_G => false,
                ADDR_WIDTH_G     => 10,
                DATA_WIDTH_G     => 16)
            port map (
                axilClk         => axilClk,                -- [in]
                axilRst         => axilRst,                -- [in]
                axilReadMaster  => axilReadMasters(1),     -- [in]
                axilReadSlave   => axilReadSlaves(1),      -- [out]
                axilWriteMaster => axilWriteMasters(1),    -- [in]
                axilWriteSlave  => axilWriteSlaves(1),     -- [out]
                drpClk          => stableClk,              -- [in]
                drpRst          => stableRst,              -- [in]
                drpReq          => open,                   -- [out]
                drpRdy          => drpRdy(TX_LANE_IDX_G),  -- [in]
                drpEn           => drpEn(TX_LANE_IDX_G),   -- [out]
                drpWe           => drpWe(TX_LANE_IDX_G),   -- [out]
                drpUsrRst       => open,                   -- [out]
                drpAddr         => drpAddr(9 + 10 * TX_LANE_IDX_G downto 0 + 10 * TX_LANE_IDX_G),  -- [out]
                drpDi           => drpDi(15 + 16 * TX_LANE_IDX_G downto 0 + 16 * TX_LANE_IDX_G),  -- [out]
                drpDo           => drpDo(15 + 16 * TX_LANE_IDX_G downto 0 + 16 * TX_LANE_IDX_G));  -- [in]


        U_XBAR : entity surf.AxiLiteCrossbar
            generic map (
                TPD_G              => TPD_G,
                NUM_SLAVE_SLOTS_G  => 1,
                NUM_MASTER_SLOTS_G => 2,
                MASTERS_CONFIG_G   => AXIL_CONFIG_C)
            port map (
                axiClk              => axilClk,
                axiClkRst           => axilRst,
                sAxiWriteMasters(0) => axilWriteMaster,
                sAxiWriteSlaves(0)  => axilWriteSlave,
                sAxiReadMasters(0)  => axilReadMaster,
                sAxiReadSlaves(0)   => axilReadSlave,
                mAxiWriteMasters    => axilWriteMasters,
                mAxiWriteSlaves     => axilWriteSlaves,
                mAxiReadMasters     => axilReadMasters,
                mAxiReadSlaves      => axilReadSlaves);
    end generate genAxiLiteToDrp_DiffLane;

end architecture mapping;
