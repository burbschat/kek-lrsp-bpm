import pyrogue as pr
import surf.axi as axi


class EvrSdBuffer(pr.Device):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)

        self.add(pr.RemoteVariable(
            name         = 'AxisState',
            description  = 'Current state of the AXI-Stream readout FSM',
            offset       = 0x0,
            bitSize      = 2,
            bitOffset    = 0,
            mode         = 'RO',
            pollInterval = 1,
            hidden       = True,
            enum         = {
                0: 'IDLE',
                1: 'DONE',
                2: 'MOVE',
            },
        ))

        self.add(pr.RemoteVariable(
            name         = 'DataFrameRxBusy',
            description  = 'Set when currently receiving a frame.',
            offset       = 0x0,
            bitSize      = 1,
            bitOffset    = 8,
            mode         = 'RO',
            # pollInterval = 0,
        ))

        self.add(pr.RemoteVariable(
            name        = 'RAM_ADDR_WIDTH_G',
            description = 'Buffer RAM width configuration',
            offset      = 0x4,
            bitSize     = 8,
            bitOffset   = 0,
            mode        = 'RO',
            disp        = '{:d}',
        ))

        self.add(pr.RemoteVariable(
            name        = 'DATA_BYTES_G',
            description = 'Frame data width (word size) configuration',
            offset      = 0x4,
            bitSize     = 8,
            bitOffset   = 8,
            mode        = 'RO',
            disp        = '{:d}',
        ))

        self.add(pr.RemoteVariable(
            name        = 'SoftTrig',
            description = 'Software trigger request',
            offset      = 0x8,
            bitSize     = 1,
            bitOffset   = 0,
            mode        = 'WO',
        ))

        self.add(pr.RemoteVariable(
            name        = 'ramRdAddrLast',
            description = 'Buffer address at which to stop when dumping over AXI-Stream. If >= 2**RAM_ADDR_WIDTH_G, data dumping stops at address 2**RAM_ADDR_WIDTH_G-1',
            offset      = 0xC,
            bitSize     = 32,
            bitOffset   = 0,
            mode        = 'RW',
        ))


class EvrDecoder(pr.Device):
    def __init__(
        self,
        n_trgs=16,  # Must match N_TRGS_G set for decoder in firmware!
        *args,
        poll_interval=1,
        **kwargs,
    ):
        super().__init__(*args, **kwargs)

        self.poll_interval = poll_interval

        # Must this be rfsoc.EvrTrgs?
        self.add(EvrTrgs(
            offset        = 0x0000_0000,
            n_trgs        = n_trgs,
            poll_interval = self.poll_interval / 10  # Poll faster for the trigger stuff
        ))

        self.add(EvrDbSd(
            offset        = 0x0010_0000,
            poll_interval = self.poll_interval
        ))


class EvrDbSd(pr.Device):
    def __init__(
        self,
        *args,
        poll_interval=1,
        **kwargs,
    ):
        super().__init__(*args, **kwargs)

        self.poll_interval = poll_interval

        self._statesEnum = {
                0x0: 'IDLE',
                0x1: 'RECEIVE',
        }

        self.add(EvrSdBuffer(
            name   = f'EvrSdBuffer',
            offset = 0x0,
        ))

        self._reg_base = 1 * 0x1000

        self.add(pr.RemoteVariable(
            name         = 'stateReg',
            description  = 'Register indicating the state of the trigger FSM',
            offset       = self._reg_base + 0x00,
            bitSize      = 8,
            mode         = 'RO',
            pollInterval = self.poll_interval,
            # These are encoding dependent and thus may depend on implementation of enums in the firmware
            enum         = self._statesEnum,
        ))

        # Publish state name as string for use in PyDM displays
        self.add(pr.LinkVariable(
            name         = "stateStr",
            description  = "String indicating the current state",
            mode         = "RO",
            dependencies = [self.stateReg],
            linkedGet    = lambda: self.getStateString(self.stateReg.value()),
        ))

        self.add(pr.RemoteVariable(
            name         = 'SwTrig',
            description  = 'Software ring buffer rigger',
            offset       = self._reg_base + 0x4,
            bitSize      = 1,
            mode         = 'WO',
            hidden       = True,
        ))

        @self.command()
        def SendSwTrig():
            self.SwTrig.set(1)

        self.add(pr.RemoteVariable(
            name         = 'checksRec',
            description  = 'Checksum received from event master',
            offset       = self._reg_base + 0x8,
            bitSize      = 16,
            mode         = 'RO',
        ))

        self.add(pr.RemoteVariable(
            name         = 'checksLoc',
            description  = 'Checksum computed locally',
            offset       = self._reg_base + 0x8,
            bitOffset    = 16,
            bitSize      = 16,
            mode         = 'RO',
        ))

        self.add(pr.RemoteVariable(
            name         = 'checksMismatch',
            description  = 'Sticky flag indicating a checksum mismatch was encountered',
            offset       = self._reg_base + 0xC,
            bitOffset    = 0,
            bitSize      = 1,
            mode         = 'RO',
            pollInterval = self.poll_interval,
        ))

        self.add(pr.RemoteVariable(
            name         = 'checksMismatchClear',
            description  = 'Write 1 to clear checksMismatch flag',
            offset       = self._reg_base + 0xC,
            bitOffset    = 1,
            bitSize      = 1,
            mode         = 'WO',
        ))

        self.add(pr.RemoteVariable(
            name         = 'SD_START_K_G',
            description  = 'Value of generic setting data buffer transmission start K character value',
            offset       = self._reg_base + 0x10,
            bitOffset    = 0,
            bitSize      = 8,
            mode         = 'RO',
        ))

        self.add(pr.RemoteVariable(
            name         = 'SD_END_K_G',
            description  = 'Value of generic setting data buffer transmission end K character value',
            offset       = self._reg_base + 0x10,
            bitOffset    = 8,
            bitSize      = 8,
            mode         = 'RO',
        ))

        self.add(pr.RemoteVariable(
            name         = 'SD_EN_G',
            description  = 'Value of generic enabling data buffer RX feature',
            offset       = self._reg_base + 0x10,
            bitOffset    = 16,
            bitSize      = 1,
            mode         = 'RO',
        ))

        self.add(pr.RemoteVariable(
            name         = 'CHECKS_EN_G',
            description  = 'Value of generic enabling data buffer checksum checking feature',
            offset       = self._reg_base + 0x10,
            bitOffset    = 17,
            bitSize      = 1,
            mode         = 'RO',
        ))

        self.add(pr.RemoteVariable(
            name         = 'SEG_EN_G',
            description  = 'Value of generic enabling segmented data buffer feature',
            offset       = self._reg_base + 0x10,
            bitOffset    = 18,
            bitSize      = 1,
            mode         = 'RO',
        ))

        self.add(pr.RemoteVariable(
            name         = 'SD_BUFF_ADDR_WIDTH_G',
            description  = 'Value of generic setting data buffer address width',
            offset       = self._reg_base + 0x14,
            bitOffset    = 0,
            bitSize      = 32,
            mode         = 'RO',
        ))

    def getStateString(self, stateIdx):
        if stateIdx in self._statesEnum:
            return self._statesEnum[stateIdx]
        else:
            return "UNDEFINED"



class EvrTrgs(pr.Device):
    def __init__(
        self,
        n_trgs=16,  # Must match N_TRGS_G set for decoder in firmware!
        poll_interval=0.1,
        *args,
        **kwargs,
    ):
        super().__init__(*args, **kwargs)

        self.poll_interval = poll_interval

        self.n_trgs = n_trgs

        self.reset_vars = {}

        self.add(pr.LocalVariable(
            name         = "NumTrigs",
            description  = "Number of Trigger Channels",
            typeStr      = "Int32",
            value        = self.n_trgs,
            mode         = "RO",  # Fixed at initialization
            hidden       = False,
        ))

        self.add(pr.RemoteVariable(
            name         = 'ignoreIfK',
            description  = 'Ignore event code bits if corresponding k flag set',
            offset       = 0x0,
            bitOffset    = 0,
            bitSize      = 1,
            mode         = 'RW',
            hidden       = False,
        ))

        self.add(pr.RemoteVariable(
            name         = 'ignoreIfInvalid',
            description  = 'Ignore event code byte if corresponding disparity or decode error flag set',
            offset       = 0x0,
            bitOffset    = 2,
            bitSize      = 1,
            mode         = 'RW',
            hidden       = False,
        ))

        self.add(pr.RemoteVariable(
            name         = 'eventCode',
            description  = 'Value of last received event code',
            offset       = 0x4,
            bitOffset    = 0,
            bitSize      = 8,
            mode         = 'RO',
            pollInterval = self.poll_interval,
            hidden       = False,
        ))

        event_map_base = 0x08
        event_map_last = event_map_base + ((self.n_trgs - 1) // 4) * 4
        trg_count_base = event_map_last + 0x04
        trg_reset_base = trg_count_base + self.n_trgs * 4

        for i in range(self.n_trgs):
            self.add(pr.RemoteVariable(
                name         = f'trg{i}EventCode',
                description  = f'Event code on which to strobe trigger output nr. {i}',
                offset       = event_map_base + (i // 4) * 4,
                bitOffset    = (i * 8) % 32,
                bitSize      = 8,
                mode         = 'RW',
                value        = 0xFF,  # 0xFF should be unused event code (at KEK)
                hidden       = False,
            ))

            self.add(pr.RemoteVariable(
                name         = f'trg{i}Count',
                description  = f'Number of times trigger {i} has fired',
                offset       = trg_count_base + i * 4,
                bitOffset    = 0,
                bitSize      = 32,
                mode         = 'RO',
                pollInterval = self.poll_interval,
                hidden       = False,
            ))

            # TODO: Rogue appears to write the full register keeping the last
            # values from other bit offsets. I.e. if I write 1 to offset 0 then
            # 1 on the second write it actually writes 0b0011 instead of 0b0010
            # as I'd expect...
            # bulkOpEn = False does not seem to help either (seems like this
            # would be a related option)...
            reset_var = pr.RemoteVariable(
                name         = f'trg{i}ResetReg',
                description  = f'Reset trigger {i} counter',
                offset       = trg_reset_base + (i // 32) * 4,
                # bulkOpEn     = False,
                bitOffset    = i % 32,
                bitSize      = 1,
                mode         = 'WO',
                hidden       = True,
            )

            self.reset_vars[i] = reset_var
            self.add(reset_var)

            @self.command(name=f'trg{i}Reset')
            def reset_workaround(reset_var_ref=reset_var):
                # Workaround for set values ending up sticky...
                # TODO: Find a better way?
                reset_var_ref.set(1)
                reset_var_ref.set(0)
