# FPGA Temperature Monitor — Basys 3 / XADC

A Verilog-based FPGA temperature-monitoring project for the **Digilent Basys 3** board. The design reads the Artix-7 FPGA's internal temperature sensor using the XADC, captures the measurement through the Dynamic Reconfiguration Port (DRP), converts the ADC value to Celsius with fixed-point arithmetic, and displays the temperature on the four-digit seven-segment display.

Vivado Hardware Manager is used as an independent reference through JTAG.

## Features

- Internal FPGA temperature measurement using the XADC.
- XADC configuration through initialization registers.
- 16-sample averaging enabled for the internal temperature-sensor channel.
- DRP data capture when `DRDY` is asserted.
- Fixed-point binary-to-Celsius conversion.
- Separate integer and fractional conversion paths.
- Binary-to-BCD conversion using the Double Dabble algorithm.
- Four-digit multiplexed seven-segment display.
- ILA probes for observing DRP activity and captured data.

## Hardware and tools

| Item | Configuration |
|---|---|
| Development board | Digilent Basys 3 |
| FPGA family | Xilinx Artix-7 |
| HDL | Verilog |
| System clock / DCLK | 100 MHz |
| Temperature source | Internal XADC temperature sensor |
| Display | Four-digit seven-segment display |
| Development environment | Xilinx Vivado |

## System architecture

```text
        Artix-7 internal temperature sensor
                       |
                       v
                     XADC
           (16-sample averaging enabled)
                       |
                       v
              DRP interface / DO
                       |
                       v
              DRP data capture
             (capture when DRDY=1)
                       |
                       v
                DATA_CAPTURED
                       |
                 DATA_CAPTURED[15:4]
                       |
                       v
               Binary_To_Celsius
             (fixed-point pipeline)
                       |
                       v
              Signed 29-bit result
                       |
             +---------+---------+
             |                   |
             v                   v
       Integer path         Fraction path
       [28:16]              [15:0]
             |                   |
             v                   v
       bin_to_dec           bin_to_dec
       Flag = 1             Flag = 0
             |                   |
             +---------+---------+
                       |
                       v
              Segment_selection
             (digit multiplexing)
                       |
                       v
             seven_segment_encoding
                       |
                       v
             Basys 3 seven-segment
```

## XADC configuration

The XADC is instantiated in `XADC_Read.v`. Its configuration is provided through the XADC `INIT_xx` attributes.

### Clock divider — `INIT_42`

The Basys 3 100 MHz clock is connected to the XADC DCLK input. The divider is configured as:

```verilog
.INIT_42(16'h0800)
```

The `CD[7:0]` field is set to 8:

- DCLK = 100 MHz
- DCLK period = 10 ns
- ADCCLK = DCLK / 8 = 12.5 MHz
- ADCCLK period = 80 ns

In continuous sampling mode, the XADC requires 26 ADCCLK cycles to acquire and perform a conversion. The nominal conversion interval is therefore:

\[
T_{conversion}=26\times80\text{ ns}=2.08\ \mu s
\]

\[
f_{conversion}\approx\frac{1}{2.08\ \mu s}
\approx480.77\text{ kSPS}
\]

This is the nominal conversion rate for the conversion sequence; it is not the display update rate. The temperature display data is captured separately at 1 Hz. The configured 16-sample averaging also affects when an averaged channel result becomes available.

### Averaging mode — `INIT_40`

The current RTL uses:

```verilog
.INIT_40(16'h1000)
```

Relevant fields:

| Bit field | Value | Meaning |
|---|---:|---|
| `CAVG` (bit 15) | 0 | Calibration coefficient averaging enabled |
| `AVG1:AVG0` (bits 13:12) | `01` | Select 16-sample averaging |
| Reserved bit 14 | 0 | Reserved bit remains clear |

The averaging mode selects how many samples are used. It does not, by itself, select which channels are averaged.

### Internal channel selection — `INIT_48`

```verilog
.INIT_48(16'h0100)
```

This selects the on-chip temperature sensor (internal channel 0 in the XADC internal-channel selection mapping used by the project). The XADC calibration channel is also enabled as indicated by the configuration comments in `XADC_Read.v`.

### Internal channel averaging mask — `INIT_4A`

```verilog
.INIT_4A(16'h0100)
```

`INIT_4A` is the averaging-enable mask for internal channels corresponding to `INIT_48`. Bit 8 is set, enabling averaging for the selected on-chip temperature channel.

### Other sequence and alarm settings

The current `XADC_Read.v` also configures:

```verilog
.INIT_41(16'h2fff)
.INIT_49(16'h0000)
.INIT_4B(16'h0000)
.INIT_4C(16'h0000)
.INIT_4D(16'h0000)
.INIT_4E(16'h0000)
.INIT_4F(16'h0000)
```

- `INIT_41` selects continuous sequencer mode and disables the alarm outputs while enabling the calibration settings specified by its calibration bits.
- `INIT_49` disables auxiliary-channel selection.
- `INIT_4B` disables averaging for auxiliary channels.
- `INIT_4C` and `INIT_4D` leave bipolar selection disabled.
- `INIT_4E` and `INIT_4F` leave extended acquisition-time selection at its default setting.

## DRP data capture

The XADC instance is in `XADC_Read.v`. The top-level module `DIE_Temp_Read_TOP.v` connects the XADC signals to `DRP_Timing.v`.

In the current implementation:

- `DEN` is driven by `EOC`.
- `DWE` is tied low because the design reads measurement data rather than writing configuration data during operation.
- `DADDR` is initialized to `7'h00`, the temperature measurement register address.
- `DRP_Timing` captures the XADC `DO` bus when `DRDY` is high.

The capture logic is:

```verilog
always @(posedge clk) begin
    if (I_DRP_Data_Ready) begin
        O_DATA_CAPTURE <= DO;
    end
end
```

The captured 16-bit word is named `DATA_CAPTURED` in the top-level module.

The 12-bit ADC value supplied to the temperature-conversion module is:

```verilog
.DATA_CAPTURED[15:4]
```

More explicitly, the top-level connection is:

```verilog
.ADC_BINARY(DATA_CAPTURED[15:4])
```

The lower four bits are not used in the 12-bit ADC conversion value.

## Binary-to-Celsius conversion

`Binary_To_Celsius.v` converts the 12-bit ADC measurement into a signed fixed-point Celsius result.

The temperature equation is:

\[
T(^{\circ}C)=\frac{ADC\times503.975}{4096}-273.15
\]

The current RTL uses these constants:

```verilog
reg [15:0] MULTIPLICATION_FACTOR = 16'd8065; // U0.16
reg [27:0] SUBSTRACTION_FACTOR   = 28'd17901158; // U12.16
```

The multiplication factor is an integer approximation of:

\[
\frac{503.975}{4096}\times2^{16}
\]

The subtraction constant represents 273.15 in U12.16:

\[
273.15\times2^{16}=17,901,158.4
\]

The implemented integer constant is `17,901,158`.

The sequential arithmetic is:

```verilog
always @(posedge clk) begin
    MULT_RESULT <= ADC_BINARY * MULTIPLICATION_FACTOR;
    TEMP_RESULT <= $signed({1'b0,MULT_RESULT})
                 - $signed({1'b0,SUBSTRACTION_FACTOR});
end
```

Because nonblocking assignments are used, `TEMP_RESULT` uses the previous clock cycle's `MULT_RESULT`. The module therefore has a two-stage registered arithmetic pipeline.

The output `O_RESULT` carries the 29-bit signed fixed-point temperature result.

## Integer and fractional conversion

`Segment_selection.v` splits the signed fixed-point temperature result into two fields:

- Integer input: `binnumb[28:16]` (13 bits, connected with `BINWIDTH=12`).
- Fractional input: `binnumb[15:0]` (16 bits, connected with `BINWIDTH=15`).

The shared `bin_to_dec.v` module uses its `Flag` input to select the conversion path:

- `Flag = 1`: signed integer conversion. The sign is extracted and the magnitude is converted to BCD.
- `Flag = 0`: fractional conversion. The 16-bit fraction is treated as unsigned, multiplied by 10, shifted right by 16, and then converted to BCD.

The fractional path currently uses:

```verilog
localparam [3:0] SCALING_FACTER = 4'd10;

Product = $unsigned(binary_number) * SCALING_FACTER;
new_abs_bin_number = Product >> 16;
```

The current source has the rounding addition commented out:

```verilog
// new_abs_bin_number = (Product + 20'd32768) >> 16;
new_abs_bin_number = Product >> 16;
```

Therefore, the current implementation **truncates** the scaled fractional value rather than rounding it. This is important when interpreting the displayed tenths digit.

The Double Dabble algorithm converts the scaled integer to BCD. The module exposes five BCD digit nibbles: ones, tens, hundreds, thousands, and ten-thousands.

## Seven-segment display

`Segment_selection.v` controls digit multiplexing and data capture. `seven_segment_encoding.v` converts a 4-bit digit code into the seven active-low segment outputs.

### Display refresh

The current RTL uses:

```verilog
localparam CLOCK_FREQENCY = 100000000;
localparam REFRESH_RATE = 100;
localparam CLOCK_CYCLES_PER_DIGIT =
    CLOCK_FREQENCY / (REFRESH_RATE * 4);
```

This gives:

- 250,000 clock cycles per digit.
- 2.5 ms per digit.
- 10 ms for a complete four-digit scan.
- Approximately 100 complete display refreshes per second.

### Temperature data update

The displayed BCD values are captured into holding registers once per second:

```verilog
localparam DATA_UPDATE_RATE = 1;
```

This is separate from the faster digit-multiplexing refresh.

### Digit assignment

The current digit selection is:

| `digit_select` | Enabled digit | Display data |
|---|---|---|
| `00` | `an0` | Fractional ones digit |
| `01` | `an1` | Integer ones digit |
| `10` | `an2` | Integer tens digit |
| `11` | `an3` | Minus sign when negative; otherwise blank |

The decimal point is active-low and is enabled with the integer ones digit:

```verilog
assign dp = (digit_select == 2'b01) ? 1'b0 : 1'b1;
```

This places the decimal point between the integer and fractional digits. For example, the four display positions can represent a temperature such as `38.7`.

The seven-segment decoder supports decimal digits 0–9, a minus sign (`4'hA`), and blank (`4'hF`).

## Vivado Hardware Manager and ILA verification

Vivado Hardware Manager reads the XADC/System Monitor through JTAG. The dashboard used during testing was configured with a JTAG scan rate of 1 second.

The FPGA and Vivado dashboard are independent readers of the same XADC measurement system:

- FPGA: reads through the DRP interface.
- Vivado Hardware Manager: reads through JTAG.

Both paths can retrieve measurements at different instants. The FPGA also captures its display data at 1 Hz. Since the two update paths are not synchronized, their displayed temperatures are not guaranteed to correspond to the exact same averaged conversion result.

ILA is instantiated in `DIE_Temp_Read_TOP.v` to observe the DRP handshake and captured XADC data. The monitored signals include `DEN_SIGNAL`, `DRDY_SIGNAL`, `DO_SIGNAL`, `DATA_CAPTURED`, and `BUSY_SIGNAL`.

## RTL source files

| File | Responsibility |
|---|---|
| `XADC_Read(10).v` | XADC primitive instantiation and initialization-register configuration |
| `DRP_Timing(20261227-230147).v` | Captures the DRP output bus when `DRDY` is asserted |
| `Binary_To_Celsius.v` | Converts the 12-bit ADC measurement into signed fixed-point Celsius |
| `bin_to_dec.v` | Converts signed integer or unsigned fractional binary input into BCD digits |
| `Segment_selection.v` | Captures display digits, selects the active anode, and controls the decimal point |
| `seven_segment_encoding.v` | Decodes a 4-bit digit code into seven segment outputs |
| `DIE_Temp_Read_TOP(10).v` | Top-level module connecting the XADC, DRP capture, temperature conversion, display, LEDs, and ILA |

## Suggested GitHub repository structure

```text
FPGA-Temperature-Monitor/
├── README.md
├── rtl/
│   ├── XADC_Read.v
│   ├── DRP_Timing.v
│   ├── Binary_To_Celsius.v
│   ├── bin_to_dec.v
│   ├── Segment_selection.v
│   ├── seven_segment_encoding.v
│   └── DIE_Temp_Read_TOP.v
├── constraints/
│   └── Basys3.xdc
├── docs/
│   └── REGISTOR_ACTIVATION.pdf
└── images/
    ├── xadc_dashboard.png
    └── ila_capture.png
```

The filenames in the suggested structure are simplified. Rename or retain the current filenames consistently when adding the files to GitHub.

## Implementation summary

The project integrates XADC configuration, DRP-based temperature acquisition, fixed-point Celsius conversion, BCD digit conversion, and multiplexed seven-segment display control. Vivado Hardware Manager provides JTAG-based temperature monitoring, while ILA supports observation of the FPGA's DRP interface.

## References

- AMD/Xilinx, **7 Series FPGAs and Zynq-7000 SoC XADC Dual 12-Bit 1 MSPS Analog-to-Digital Converter User Guide (UG480)**.
- Digilent, **Basys 3 FPGA Board Reference Manual**.
- Xilinx Vivado Hardware Manager documentation.
- Project register notes: `REGISTOR ACTIVATION` (included in the repository's `docs/` directory).
