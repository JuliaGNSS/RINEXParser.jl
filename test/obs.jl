@testset "observation file" begin
    header = RinexObsHeader(
        marker_name = "TEST",
        receiver_type = "GNSSReceiver.jl",
        antenna_type = "UNKNOWN",
        approx_position = (4141446.0044, 604023.0011, 4796597.5545),
        obs_codes = ['G' => ["C1C", "L1C", "D1C", "S1C"]],
        interval = 1.0,
        clock_offset_applied = false,
        leap_seconds = 18,
    )
    epoch = ObsEpoch(
        DateTime(2020, 1, 1, 0, 0, 30),
        [
            SatObs(
                'G',
                2,
                [
                    ObsValue(21234567.89),
                    ObsValue(111583948.752, lli = 0, ssi = 7),
                    ObsValue(-1234.567),
                    ObsValue(45.2),
                ],
            ),
            SatObs(
                'G',
                13,
                [ObsValue(23456789.012), nothing, ObsValue(2345.678), ObsValue(38.1)],
            ),
        ],
        clock_offset = -1.23456789e-4,
    )

    lines = written_lines(w -> write_epoch!(w, epoch), RinexObsWriter, header)

    @testset "header records" begin
        @test label(lines[1]) == "RINEX VERSION / TYPE"
        @test content(lines[1]) == "     3.05           OBSERVATION DATA    G: GPS"
        expected_labels = [
            "RINEX VERSION / TYPE",
            "PGM / RUN BY / DATE",
            "MARKER NAME",
            "MARKER TYPE",
            "OBSERVER / AGENCY",
            "REC # / TYPE / VERS",
            "ANT # / TYPE",
            "APPROX POSITION XYZ",
            "ANTENNA: DELTA H/E/N",
            "SYS / # / OBS TYPES",
            "INTERVAL",
            "TIME OF FIRST OBS",
            "RCV CLOCK OFFS APPL",
            "SYS / PHASE SHIFT",
            "GLONASS SLOT / FRQ #",
            "GLONASS COD/PHS/BIS",
            "LEAP SECONDS",
            "END OF HEADER",
        ]
        header_lines = lines[1:findfirst(l->label(l)=="END OF HEADER", lines)]
        @test label.(header_lines) == expected_labels
        @test all(length(l) <= 80 for l in header_lines)
        @test content(lines[8]) == "  4141446.0044   604023.0011  4796597.5545"
        @test content(lines[10]) == "G    4 C1C L1C D1C S1C"
        # Time of first obs is taken from the first epoch.
        @test content(lines[12]) == "  2020     1     1     0     0   30.0000000     GPS"
        @test content(lines[13]) == "     0"
        @test content(lines[14]) == "G L1C"
    end

    @testset "epoch record" begin
        epoch_line = lines[findfirst(startswith(">"), lines)]
        @test first(epoch_line, 35) == "> 2020 01 01 00 00 30.0000000  0  2"
        # Receiver clock offset occupies columns 42-56 (F15.12).
        @test epoch_line[42:56] == "-0.000123456789"
        sat_lines = lines[(end-1):end]
        @test first(sat_lines[1], 3) == "G02"
        # Value in columns 4-17, then one column each for LLI and SSI.
        @test sat_lines[1][4:17] == "  21234567.890"
        @test sat_lines[1][20:35] == " 111583948.75207"
        @test sat_lines[2] ==
              "G13" *
              "  23456789.012" *
              "  " *
              " "^16 *
              "      2345.678" *
              "  " *
              "        38.100" *
              "  "
    end

    @testset "more than 13 obs types use continuation lines" begin
        many = [
            "C1C",
            "L1C",
            "D1C",
            "S1C",
            "C2W",
            "L2W",
            "D2W",
            "S2W",
            "C2L",
            "L2L",
            "D2L",
            "S2L",
            "C5Q",
            "L5Q",
            "D5Q",
            "S5Q",
        ]
        wide = RinexObsHeader(
            obs_codes = ['G' => many],
            phase_shifts = aligned_phase_shifts(['G' => many]),
        )
        lines = written_lines(w -> nothing, RinexObsWriter, wide)
        type_lines = filter(l -> label(l) == "SYS / # / OBS TYPES", lines)
        @test length(type_lines) == 2
        @test content(type_lines[1]) ==
              "G   16 C1C L1C D1C S1C C2W L2W D2W S2W C2L L2L D2L S2L C5Q"
        @test content(type_lines[2]) == "       L5Q D5Q S5Q"
    end

    @testset "observation count must match header" begin
        bad = ObsEpoch(DateTime(2020, 1, 1), [SatObs('G', 1, [ObsValue(1.0)])])
        writer = RinexObsWriter(IOBuffer(), header)
        @test_throws ArgumentError write_epoch!(writer, bad)
    end

    @testset "observations addressed by observation code" begin
        # The same satellite record as above, built from codes in an
        # order of its own instead of the header's.
        same(a::SatObs, b::SatObs) =
            a.satellite_system == b.satellite_system &&
            a.prn == b.prn &&
            a.observations == b.observations

        by_code = SatObs(
            header,
            'G',
            2,
            "L1C" => ObsValue(111583948.752; lli = 0, ssi = 7),
            "S1C" => 45.2,
            "C1C" => 21234567.89,
            :D1C => -1234.567,
        )
        @test same(by_code, first(epoch.satellites))

        # Observation codes the header declares but the call does not
        # mention stay blank, and so does an explicit `nothing`. Any
        # iterable of pairs works, which is what a receiver collects when
        # the available observables vary per satellite.
        sparse = SatObs(
            header,
            'G',
            13,
            ["C1C" => 23456789.012, "L1C" => nothing, "D1C" => 2345.678, "S1C" => 38.1],
        )
        @test same(sparse, last(epoch.satellites))
        @test SatObs(header, 'G', 7).observations == fill(nothing, 4)

        # A writer stands in for its header, which is what a receiver holds.
        writer = RinexObsWriter(IOBuffer(), header)
        @test same(
            SatObs(writer, 'G', 2, "C1C" => 21234567.89),
            SatObs(header, 'G', 2, "C1C" => 21234567.89),
        )

        @test_throws ArgumentError SatObs(header, 'G', 2, "C2W" => 1.0)
        @test_throws ArgumentError SatObs(header, 'E', 2, "C1C" => 1.0)
        @test_throws ArgumentError SatObs(header, 'G', 2, "C1C" => 1.0, "C1C" => 2.0)
        # Neither half of a pair falls through to a conversion error.
        @test_throws ArgumentError SatObs(header, 'G', 2, 1 => 1.0)
        @test_throws ArgumentError SatObs(header, 'G', 2, "C1C" => "21234567.890")
        @test_throws ArgumentError SatObs(header, 'G', 2, [ObsValue(1.0)])
    end

    @testset "the header can be completed until it is written" begin
        lazy = RinexObsHeader(obs_codes = ['G' => ["C1C"]])
        lines = written_lines(RinexObsWriter, lazy) do writer
            writer.header.approx_position = (4141446.0044, 604023.0011, 4796597.5545)
            writer.header.leap_seconds = 18
            writer.header.marker_name = "ROOF-1"
            write_epoch!(writer, ObsEpoch(DateTime(2020, 1, 1), SatObs[]))
        end
        @test content(lines[findfirst(l -> label(l) == "MARKER NAME", lines)]) == "ROOF-1"
        @test content(lines[findfirst(l -> label(l) == "APPROX POSITION XYZ", lines)]) ==
              "  4141446.0044   604023.0011  4796597.5545"
        @test !isnothing(findfirst(l -> label(l) == "LEAP SECONDS", lines))
    end

    @testset "the time system follows the constellation" begin
        function time_system(obs_codes)
            lines = written_lines(
                w -> write_epoch!(w, ObsEpoch(DateTime(2020, 1, 1), SatObs[])),
                RinexObsWriter,
                RinexObsHeader(; obs_codes),
            )
            record = only(filter(l -> label(l) == "TIME OF FIRST OBS", lines))
            last(split(content(record)))
        end
        @test time_system(['G' => ["C1C"]]) == "GPS"
        @test time_system(['E' => ["C1C"]]) == "GAL"
        @test time_system(['C' => ["C2I"]]) == "BDT"
        # A mixed file is written in GPS time.
        @test time_system(['G' => ["C1C"], 'E' => ["C1C"]]) == "GPS"
    end

    @testset "a record is never silently shifted out of alignment" begin
        write_value(value; kwargs...) = body_lines(
            written_lines(
                w -> write_epoch!(
                    w,
                    ObsEpoch(
                        DateTime(2020, 1, 1),
                        [SatObs('G', 1, [ObsValue(value; kwargs...)])],
                    ),
                ),
                RinexObsWriter,
                RinexObsHeader(obs_codes = ['G' => ["C1C"]]),
            ),
        )[2]

        # A measurement that is not available leaves its field blank, which
        # is what RINEX means by "no observation" - "NaN" would keep the
        # columns aligned and be read back as a number.
        @test write_value(NaN) == "G01" * " "^16
        @test write_value(Inf; lli = 0, ssi = 7) == "G01" * " "^16
        # The widest value the field holds, and the first one it does not.
        @test write_value(9999999999.999) == "G01" * "9999999999.999" * "  "
        @test write_value(-999999999.999) == "G01" * "-999999999.999" * "  "
        @test_throws ArgumentError write_value(1e10)
        @test_throws ArgumentError write_value(-1e9)
        # An indicator holds a single column, so any digit passes - a
        # receiver reports ssi = 0 for a signal strength it does not have -
        # and anything wider does not.
        @test write_value(1.0; lli = 0, ssi = 0) == "G01" * "         1.000" * "00"
        @test_throws ArgumentError ObsValue(1.0; lli = 10)
        @test_throws ArgumentError ObsValue(1.0; ssi = -1)
        # The seconds of the epoch record are a fixed field like any other.
        seconds(fractional_second) = write_epoch!(
            RinexObsWriter(IOBuffer(), RinexObsHeader(obs_codes = ['G' => ["C1C"]])),
            ObsEpoch(DateTime(2020, 1, 1), SatObs[]; fractional_second),
        )
        @test isnothing(seconds(1.0e-5))
        @test_throws ArgumentError seconds(NaN)
        # So does the receiver clock offset of the epoch record.
        offset(value) = write_epoch!(
            RinexObsWriter(
                IOBuffer(),
                RinexObsHeader(obs_codes = ['G' => ["C1C"]], clock_offset_applied = false),
            ),
            ObsEpoch(DateTime(2020, 1, 1), SatObs[]; clock_offset = value),
        )
        @test isnothing(offset(-0.999))
        @test_throws ArgumentError offset(100.0)
        # And so does the two-column satellite number.
        @test_throws ArgumentError write_epoch!(
            RinexObsWriter(IOBuffer(), RinexObsHeader(obs_codes = ['G' => ["C1C"]])),
            ObsEpoch(DateTime(2020, 1, 1), [SatObs('G', 100, [ObsValue(1.0)])]),
        )
    end

    @testset "epochs are written without allocating per field" begin
        obs_codes = ['G' => ["C1C", "L1C", "D1C", "S1C", "C5Q", "L5Q", "D5Q", "S5Q"]]
        many = RinexObsHeader(
            obs_codes = obs_codes,
            phase_shifts = aligned_phase_shifts(obs_codes),
            clock_offset_applied = false,
        )
        sats = [
            SatObs(
                many,
                'G',
                prn,
                (code => 2.1e7 + prn for code in last(many.obs_codes[1]))...,
            ) for prn = 1:30
        ]
        epoch = ObsEpoch(DateTime(2020, 1, 1), sats; clock_offset = -1.2e-4)
        writer = RinexObsWriter(devnull, many)
        write_epoch!(writer, epoch)                       # compile and write the header
        allocated = @allocated for _ = 1:10
            write_epoch!(writer, epoch)
        end
        # A per-field string would be some 90 kB for these 240 observations;
        # the record buffer needs none of it.
        @test allocated / 10 < 1024
    end
end

@testset "event flags that carry no observations are rejected" begin
    satellites = [SatObs('G', 1, [ObsValue(1.0)])]
    @test ObsEpoch(DateTime(2020, 1, 1), satellites; flag = 0).flag == 0
    # A power failure since the previous epoch is still an observation
    # record, so it is the one other flag this writer produces.
    @test ObsEpoch(DateTime(2020, 1, 1), satellites; flag = 1).flag == 1
    # Flags 2-5 introduce header records, which this writer does not write:
    # the satellite lines it would append are not what follows such a line.
    for flag in (2, 3, 4, 5, 6, -1)
        @test_throws ArgumentError ObsEpoch(DateTime(2020, 1, 1), satellites; flag = flag)
    end
end

@testset "the loss-of-lock indicator is three bits" begin
    @test ObsValue(1.0; lli = 7).lli == 7
    @test_throws ArgumentError ObsValue(1.0; lli = 8)
    # The signal strength keeps its own range, 0 included: it is what a
    # receiver reports for a projection it does not have yet.
    @test ObsValue(1.0; ssi = 9).ssi == 9
    @test ObsValue(1.0; ssi = 0).ssi == 0
    @test_throws ArgumentError ObsValue(1.0; ssi = 10)
end

@testset "the time of the first observation reaches the header" begin
    # Taken from the first epoch, it is assigned to the header, so that the
    # file can be named from the header once it has been written.
    header = RinexObsHeader(obs_codes = ['G' => ["C1C"]], interval = 30.0)
    epoch = ObsEpoch(
        DateTime(2020, 6, 8, 10, 0, 0),
        [SatObs('G', 1, [ObsValue(1.0)])];
        fractional_second = 1.234e-4,
    )
    lines = written_lines(RinexObsWriter, header) do writer
        write_epoch!(writer, epoch)
        @test writer.header.time_of_first_obs == DateTime(2020, 6, 8, 10, 0, 0)
    end
    @test header.time_of_first_obs == DateTime(2020, 6, 8, 10, 0, 0)
    @test rinex_filename(header; station = "ROOF", country = "DEU") ==
          "ROOF00DEU_R_20201601000_00U_30S_GO.rnx"
    # The record carries the sub-millisecond part of the epoch the time came
    # from; the field is wide enough for it.
    first_obs = only(filter(l -> label(l) == "TIME OF FIRST OBS", lines))
    @test content(first_obs) == "  2020     6     8    10     0    0.0001234     GPS"

    # A time the header was given has no fractional part of its own.
    given = RinexObsHeader(
        obs_codes = ['G' => ["C1C"]],
        time_of_first_obs = DateTime(2020, 6, 8, 10, 0, 0),
    )
    lines = written_lines(RinexObsWriter, given) do writer
        write_epoch!(writer, epoch)
    end
    first_obs = only(filter(l -> label(l) == "TIME OF FIRST OBS", lines))
    @test content(first_obs) == "  2020     6     8    10     0    0.0000000     GPS"
end

@testset "phase shifts say what was done to the carrier phase" begin
    # Section 5.2.12 gives the record three readings, and the file has to
    # pick one: a correction, a zero for data that arrived aligned, or a
    # blank for the reference signal of the band.
    header = RinexObsHeader(
        obs_codes = ['G' => ["C1C", "L1C", "L2S", "L2W"], 'E' => ["L1B", "L8Q"]],
        phase_shifts = [
            PhaseShift('G', "L2S", -0.25),
            PhaseShift('G', "L2W", 0.0),
            PhaseShift('E', "L8Q", -0.25; satellites = [3, 5]),
        ],
    )
    lines = written_lines(RinexObsWriter, header) do writer
    end
    shifts = filter(l -> label(l) == "SYS / PHASE SHIFT", lines)
    @test content.(shifts) == [
        "G L1C",
        "G L2S -0.25000",
        "G L2W  0.00000",
        "E L1B",
        "E L8Q -0.25000  02 E03 E05",
    ]
    # The correction lands in the columns the format gives it, F8.5 after
    # the code, and the satellite count in columns 17-18.
    @test shifts[2][1:14] == "G L2S -0.25000"
    @test shifts[5][15:18] == "  02"

    # More than ten satellites continue on further records, indented past
    # the fields they repeat.
    many = RinexObsHeader(
        obs_codes = ['G' => ["L2S"]],
        phase_shifts = [PhaseShift('G', "L2S", -0.25; satellites = 1:12)],
    )
    lines = written_lines(RinexObsWriter, many) do writer
    end
    shifts = filter(l -> label(l) == "SYS / PHASE SHIFT", lines)
    @test length(shifts) == 2
    @test content(shifts[1]) == "G L2S -0.25000  12 G01 G02 G03 G04 G05 G06 G07 G08 G09 G10"
    @test content(shifts[2]) == " "^18 * " G11 G12"

    # A shift naming a code the header does not declare is a typo, not a
    # record, and is caught when the writer is created.
    @test_throws ArgumentError RinexObsWriter(
        IOBuffer(),
        RinexObsHeader(
            obs_codes = ['G' => ["L1C"]],
            phase_shifts = [PhaseShift('G', "L2S", -0.25)],
        ),
    )
    # The reference signal of a band is not shifted against itself; zero
    # says it arrived aligned, which it always does.
    @test_throws ArgumentError PhaseShift('G', "L1C", 0.25)
    @test_throws ArgumentError PhaseShift('C', "L1S", -0.5; satellites = [19])
    @test PhaseShift('E', "L1B", 0.0).correction == 0.0
    @test PhaseShift('G', "L2W", 0.0).correction == 0.0
    # The record corrects a carrier phase, not a pseudorange.
    @test_throws ArgumentError PhaseShift('G', "C1C", 0.0)
    @test_throws ArgumentError PhaseShift('X', "L1C", 0.0)
end

@testset "a phase code is written blank only if it needed no correction" begin
    # Galileo L1C is aligned to L1B by +1/2 cycle, so a blank record would
    # claim a reference signal it is not.
    @test_throws ArgumentError RinexObsWriter(
        IOBuffer(),
        RinexObsHeader(obs_codes = ['E' => ["C1C", "L1C"]]);
        version = 3.05,
    )
    stated = RinexObsHeader(
        obs_codes = ['E' => ["C1C", "L1C"]],
        phase_shifts = [PhaseShift('E', "L1C", phase_correction('E', "L1C"))],
    )
    lines = written_lines(RinexObsWriter, stated) do writer
    end
    @test content.(filter(l -> label(l) == "SYS / PHASE SHIFT", lines)) ==
          ["E L1C  0.50000"]
    # A code the table only requires aligned needs a shift all the same.
    @test_throws ArgumentError RinexObsWriter(
        IOBuffer(),
        RinexObsHeader(obs_codes = ['E' => ["C1X", "L1X"]]);
        version = 3.05,
    )
    # A shift for some of the satellites states the code too: section 5.2.12
    # names the satellites a correction affects, and the others had none.
    partial = RinexObsHeader(
        obs_codes = ['G' => ["L2S"]],
        phase_shifts = [PhaseShift('G', "L2S", -0.25; satellites = [1])],
    )
    @test RinexObsWriter(IOBuffer(), partial; version = 3.05) isa RinexObsWriter
    # The reference signals, the codes the table aligns with no correction
    # ("None", as GPS L2W in the example header of the spec), and the codes
    # the table states no alignment for keep their blank record.
    blank = RinexObsHeader(
        obs_codes = [
            'G' => ["L1C", "L2P", "L2W", "L2D", "L5I", "L1Y"],
            'R' => ["L4B", "L6X"],
            'J' => ["L2L", "L6E"],
            'C' => ["L2I", "L1D", "L1S", "L7D"],
            'S' => ["L1C", "L5Q"],
        ],
    )
    lines = written_lines(RinexObsWriter, blank) do writer
    end
    @test all(
        l -> length(content(l)) == 5,
        filter(l -> label(l) == "SYS / PHASE SHIFT", lines),
    )
    # And a code added after the writer was created is caught on the header
    # write.
    writer = RinexObsWriter(
        IOBuffer(),
        RinexObsHeader(obs_codes = ['G' => ["L1C"]]);
        version = 3.05,
    )
    push!(last(writer.header.obs_codes[1]), "L5Q")
    @test_throws ArgumentError close(writer)
end

@testset "Table A23 gives the reference and the correction of a phase" begin
    @test RINEXParser.reference_code('G', "L2S") == "L2P"
    @test phase_correction('G', "L2S") === -0.25
    @test RINEXParser.reference_code('E', "L1C") == "L1B"
    @test phase_correction('E', "L1C") === 0.5
    @test phase_correction('E', "L6C") === -0.5
    @test RINEXParser.reference_code('E', "L1B") == "L1B"
    @test phase_correction('E', "L1B") === 0.0
    # "None" is a correction of zero to a signal that is not the reference.
    @test RINEXParser.reference_code('G', "L2W") == "L2P"
    @test phase_correction('G', "L2W") === 0.0
    # A band can hold several references: BDS B1C and B1A share band 1,
    # and B2 and B2b share band 7.
    @test RINEXParser.reference_code('C', "L1P") == "L1D"
    @test RINEXParser.reference_code('C', "L1L") == "L1S"
    @test RINEXParser.reference_code('C', "L7Q") == "L7I"
    @test RINEXParser.reference_code('C', "L7Z") == "L7D"
    # A phase that must be aligned without a number, or whose correction
    # depends on the satellite, has no correction to give.
    @test isnothing(phase_correction('G', "L5X"))
    @test isnothing(phase_correction('G', "L2C"))
    @test isnothing(phase_correction('J', "L1S"))
    @test RINEXParser.reference_code('G', "L2C") == "L2P"
    # The quadrature components of BDS B1 and B3 and of GLONASS G3 are among
    # them, unlike the -1/4 of BDS B2 L7Q.
    for (satellite_system, code) in [('C', "L2Q"), ('C', "L6Q"), ('R', "L3Q")]
        @test isnothing(phase_correction(satellite_system, code))
    end
    @test phase_correction('C', "L7Q") === -0.25
    # And codes the table leaves out have neither.
    for (satellite_system, code) in [
        ('S', "L1C"),
        ('G', "L1Y"),
        ('E', "L1A"),
        ('J', "L1Z"),
        # L1Sb is a code of RINEX 3.05 only, the M code of the RMP antenna of 4.02 only.
        ('J', "L1B"),
        ('G', "L1R"),
    ]
        @test isnothing(RINEXParser.reference_code(satellite_system, code))
        @test isnothing(phase_correction(satellite_system, code))
    end
    # The codes RINEX 4 added to the table.
    @test phase_correction('J', "L1E") === phase_correction('I', "L1D") === 0.0
    @test RINEXParser.reference_code('I', "L1P") == "L1D"
    @test isnothing(phase_correction('I', "L1P"))
    # A 3.05 file, which alone states a shift, does not have them.
    @test_throws ArgumentError PhaseShift('I', "L1P", 0.0)
    @test_throws ArgumentError RINEXParser.reference_code('G', "C1C")
    @test_throws ArgumentError RINEXParser.reference_code('C', "L1I")
    @test_throws ArgumentError phase_correction('X', "L1C")

    # Every entry is a carrier phase of either version, in one group only,
    # and each group leads with its reference.
    for (satellite_system, groups) in RINEXParser.PHASE_ALIGNMENT_GROUPS
        codes = [first(entry) for group in groups for entry in group]
        @test allunique(codes)
        @test all(
            code ->
                RINEXParser.check_carrier_phase_code(satellite_system, code, 4.02) == code,
            codes,
        )
        @test all(group -> last(first(group)) === 0.0, groups)
    end
end

@testset "a phase shift that does not reach every satellite" begin
    # One code carries one record per group of satellites it corrects, so
    # every entry has to be written, not just the first one found.
    header = RinexObsHeader(
        obs_codes = ['G' => ["L2S"]],
        phase_shifts = [
            PhaseShift('G', "L2S", -0.25; satellites = [1, 2]),
            PhaseShift('G', "L2S", 0.0; satellites = [3]),
        ],
    )
    lines = written_lines(RinexObsWriter, header) do writer
    end
    @test content.(filter(l -> label(l) == "SYS / PHASE SHIFT", lines)) ==
          ["G L2S -0.25000  02 G01 G02", "G L2S  0.00000  01 G03"]

    # A satellite cannot be told two corrections for one carrier phase.
    overlapping = RinexObsHeader(
        obs_codes = ['G' => ["L2S"]],
        phase_shifts = [
            PhaseShift('G', "L2S", -0.25; satellites = [1, 2]),
            PhaseShift('G', "L2S", 0.0; satellites = [2, 3]),
        ],
    )
    @test_throws ArgumentError RinexObsWriter(IOBuffer(), overlapping)
    # An empty list already claims every satellite of the system.
    @test_throws ArgumentError RinexObsWriter(
        IOBuffer(),
        RinexObsHeader(
            obs_codes = ['G' => ["L2S"]],
            phase_shifts = [PhaseShift('G', "L2S", -0.25), PhaseShift('G', "L2S", 0.0)],
        ),
    )
    # Two codes of the same system keep their own records.
    fine = RinexObsHeader(
        obs_codes = ['G' => ["L2S", "L2W"]],
        phase_shifts = [PhaseShift('G', "L2S", -0.25), PhaseShift('G', "L2W", 0.0)],
    )
    @test RinexObsWriter(IOBuffer(), fine) isa RinexObsWriter
end

@testset "a phase shift keeps to the columns of its record" begin
    # The satellite identification is three columns, and the count of the
    # list two, so neither takes a number that would overflow them.
    @test_throws ArgumentError PhaseShift('G', "L2S", 0.0; satellites = [100])
    @test_throws ArgumentError PhaseShift('G', "L2S", 0.0; satellites = [0])
    @test_throws ArgumentError PhaseShift('G', "L2S", 0.0; satellites = 1:100)
    @test length(PhaseShift('G', "L2S", 0.0; satellites = 1:99).satellites) == 99
    # The list is a `Vector` inside an immutable shift, so it stays open to
    # `push!` after the constructor checked it; the header writer checks it
    # again rather than letting a number past its columns reach the file.
    shift = PhaseShift('G', "L2S", -0.25; satellites = [1])
    header = RinexObsHeader(obs_codes = ['G' => ["L2S"]], phase_shifts = [shift])
    io = IOBuffer()
    writer = RinexObsWriter(io, header)
    push!(shift.satellites, 100)
    @test_throws ArgumentError close(writer)
    @test isempty(filter(l -> occursin("PHASE SHIFT", l), readlines(seekstart(io))))
    # And the same for a list grown past the two columns that count it.
    grown = PhaseShift('G', "L2S", -0.25; satellites = [1])
    writer = RinexObsWriter(
        IOBuffer(),
        RinexObsHeader(obs_codes = ['G' => ["L2S"]], phase_shifts = [grown]),
    )
    append!(grown.satellites, 2:100)
    @test_throws ArgumentError close(writer)
    # F8.5 holds the corrections the ICDs define, not an arbitrary number.
    @test_throws ArgumentError PhaseShift('G', "L2S", 1000.0)
    # The constructor takes a `Real`, so the correction is converted before
    # it is measured against its field rather than after.
    @test PhaseShift('G', "L2S", 0).correction === 0.0
    @test PhaseShift('G', "L2S", -1 // 4).correction === -0.25
    @test PhaseShift('G', "L2S", Float32(-0.25)).correction === -0.25
end

@testset "the loss-of-lock indicator is set by its bits" begin
    @test loss_of_lock_indicator() == 0
    @test loss_of_lock_indicator(loss_of_lock = true) == 1
    # A phase tracked before the polarity of the carrier is resolved.
    @test loss_of_lock_indicator(half_cycle = true) == 2
    @test loss_of_lock_indicator(boc_tracking = true) == 4
    @test loss_of_lock_indicator(loss_of_lock = true, half_cycle = true) == 3
    @test loss_of_lock_indicator(
        loss_of_lock = true,
        half_cycle = true,
        boc_tracking = true,
    ) == 7
    @test ObsValue(1.0; lli = loss_of_lock_indicator(half_cycle = true)).lli == 2
end

@testset "the loss-of-lock indicator belongs to the carrier phase" begin
    header = RinexObsHeader(obs_codes = ['G' => ["C1C", "L1C", "D1C", "S1C"]])
    write_with(code, lli) = write_epoch!(
        RinexObsWriter(IOBuffer(), header),
        ObsEpoch(
            DateTime(2020, 1, 1),
            [SatObs(header, 'G', 1, code => ObsValue(1.0; lli))],
        ),
    )
    @test isnothing(write_with("L1C", 1))
    @test isnothing(write_with("L1C", 7))
    # Zero is "OK or not known", which any observation may say.
    for code in ("C1C", "D1C", "S1C")
        @test isnothing(write_with(code, 0))
        @test isnothing(write_with(code, nothing))
        @test_throws ArgumentError write_with(code, 1)
        @test_throws ArgumentError write_with(
            code,
            loss_of_lock_indicator(half_cycle = true),
        )
    end
    # A rejected epoch leaves the file as it was, like any other record.
    io = IOBuffer()
    writer = RinexObsWriter(io, header)
    write_epoch!(writer, ObsEpoch(DateTime(2020, 1, 1), SatObs[]))
    written = position(io)
    bad = SatObs(
        header,
        'G',
        1,
        "L1C" => ObsValue(1.0; lli = 1),
        "C1C" => ObsValue(1.0; lli = 1),
    )
    @test_throws ArgumentError write_epoch!(
        writer,
        ObsEpoch(DateTime(2020, 1, 1, 0, 0, 1), [bad]),
    )
    @test position(io) == written
end

@testset "the signal-strength indicator follows Table 23" begin
    # Every band edge of the table, and the values either side of it.
    @test signal_strength_indicator(0.0) == 1
    @test signal_strength_indicator(-5.0) == 1
    @test signal_strength_indicator(11.99) == 1
    @test signal_strength_indicator(12.0) == 2
    @test signal_strength_indicator(17.99) == 2
    @test signal_strength_indicator(18) == 3
    @test signal_strength_indicator(24) == 4
    @test signal_strength_indicator(29.99) == 4
    @test signal_strength_indicator(30.0) == 5
    @test signal_strength_indicator(36.0) == 6
    @test signal_strength_indicator(42.0) == 7
    @test signal_strength_indicator(48.0) == 8
    @test signal_strength_indicator(53.99) == 8
    @test signal_strength_indicator(54.0) == 9
    @test signal_strength_indicator(70.0) == 9
    # A signal strength that is not known is a blank indicator.
    @test isnothing(signal_strength_indicator(NaN))
    @test isnothing(signal_strength_indicator(Inf))
    @test isnothing(signal_strength_indicator(-Inf))
    @test isnothing(ObsValue(1.0; ssi = signal_strength_indicator(NaN)).ssi)
end

@testset "the optional signal strength and clock records" begin
    header = RinexObsHeader(
        obs_codes = ['G' => ["C1C", "S1C"]],
        signal_strength_unit = "DBHZ",
        interval = 1.0,
        clock_offset_applied = true,
        leap_seconds = 18,
    )
    lines = written_lines(RinexObsWriter, header) do writer
        write_epoch!(writer, ObsEpoch(DateTime(2020, 1, 1), SatObs[]))
    end
    header_lines = lines[1:findfirst(l->label(l)=="END OF HEADER", lines)]
    # In the order of Table A2.
    @test label.(header_lines[9:13]) == [
        "SYS / # / OBS TYPES",
        "SIGNAL STRENGTH UNIT",
        "INTERVAL",
        "TIME OF FIRST OBS",
        "RCV CLOCK OFFS APPL",
    ]
    @test content(header_lines[10]) == "DBHZ"
    @test content(header_lines[13]) == "     1"
    @test all(length(l) <= 80 for l in header_lines)

    not_applied = RinexObsHeader(obs_codes = ['G' => ["C1C"]], clock_offset_applied = false)
    lines = written_lines(w -> nothing, RinexObsWriter, not_applied)
    @test content(only(filter(l -> label(l) == "RCV CLOCK OFFS APPL", lines))) == "     0"

    # Both are optional, and left out unless they are given.
    lines = written_lines(
        w -> nothing,
        RinexObsWriter,
        RinexObsHeader(obs_codes = ['G' => ["C1C"]]),
    )
    @test !any(l -> label(l) in ("SIGNAL STRENGTH UNIT", "RCV CLOCK OFFS APPL"), lines)

    # The unit is an A20 field.
    @test_throws ArgumentError RinexObsWriter(
        IOBuffer(),
        RinexObsHeader(obs_codes = ['G' => ["S1C"]], signal_strength_unit = "D"^21),
    )
end

@testset "observation codes follow RINEX 3.05 Tables 14-20" begin
    function accepts(satellite_system, codes...)
        obs_codes = [satellite_system => collect(codes)]
        header = RinexObsHeader(
            obs_codes = obs_codes,
            phase_shifts = aligned_phase_shifts(obs_codes),
        )
        RinexObsWriter(IOBuffer(), header; version = 3.05) isa RinexObsWriter
    end
    # The header states a shift for a carrier phase as `accepts` does, so a
    # rejection comes from the code and not from a missing PhaseShift.
    rejects(satellite_system, code) =
        try
            obs_codes = [satellite_system => [code]]
            RinexObsWriter(
                IOBuffer(),
                RinexObsHeader(
                    obs_codes = obs_codes,
                    phase_shifts = aligned_phase_shifts(obs_codes),
                );
                version = 3.05,
            )
            false
        catch error
            error isa ArgumentError
        end

    # The codes of the example records of Table 21.
    @test accepts('G', split("C1C L1C D1C S1C C1W S1W C2W L2W D2W S2W C2L L2L D2L S2L")...)
    @test accepts('G', split("C5Q L5Q D5Q S5Q C1L L1L D1L S1L")...)
    @test accepts('E', split("C1C L1C D1C S1C C6C L6C D6C S6C C5Q L5Q D5Q S5Q C7Q")...)
    @test accepts('E', split("L7Q D7Q S7Q C8Q L8Q D8Q S8Q")...)
    @test accepts('S', split("C1C L1C D1C S1C C5I L5I D5I S5I")...)
    @test accepts('R', split("C1C L1C D1C S1C C1P L1P D1P S1P C2P L2P D2P S2P C2C")...)
    @test accepts('R', split("L2C D2C S2C C3Q L3Q D3Q S3Q C4A L6X")...)
    @test accepts('C', split("C1P L1P D1P S1P C5P L5P D5P S5P C2I L2I D2I S2I C7I")...)
    @test accepts('C', split("L7I D7I S7I C6I L6I D6I S6I C7D L7P C8X C6Z")...)
    @test accepts('J', split("C1C L1C D1C S1C C2L L2L D2L S2L C5Q L5Q D5Q S5Q C1L")...)
    @test accepts('J', split("L1L D1L S1L C1Z L1Z D1Z S1Z C5D C6E L1B")...)
    @test accepts('I', split("C5A L5B D5C S5X C9A L9X")...)

    # BDS B1I is band 2; band 1 is B1C and B1A.
    @test rejects('C', "C1I")
    @test rejects('C', "C1C")
    # Galileo E5b and BDS B2b share band 7, each under its own attributes.
    @test rejects('E', "C7D")
    @test rejects('C', "C7C")
    # Bands a system does not have.
    @test rejects('G', "C6C")
    @test rejects('E', "C2C")
    @test rejects('S', "C2C")
    # The codeless GPS tracking measures no pseudorange.
    @test accepts('G', "L1N", "D2N", "S2N")
    @test rejects('G', "C1N")
    @test rejects('G', "C2N")
    # Every field must be given, in uppercase.
    @test rejects('G', "C1")
    @test rejects('G', "C1 ")
    @test rejects('G', "c1c")
    @test rejects('G', "C1CX")
    @test rejects('G', "P1C")
    # Except the receiver channel number, whose attribute is blank.
    @test accepts('G', "C1C", "X1 ")
    @test rejects('G', "X1C")
    @test rejects('G', "X6 ")

    # A phase shift names a carrier phase of the tables too, which catches
    # the code before the header is built.
    @test_throws ArgumentError PhaseShift('C', "L1I", 0.0)
    @test PhaseShift('C', "L2I", 0.0).code == "L2I"
    # And so does a header completed after the writer was created.
    writer = RinexObsWriter(IOBuffer(), RinexObsHeader(obs_codes = ['G' => ["C1C"]]))
    push!(last(writer.header.obs_codes[1]), "C1I")
    @test_throws ArgumentError close(writer)
end

@testset "the seconds of an epoch stay below 60" begin
    header() = RinexObsHeader(obs_codes = ['G' => ["C1C"]])
    function epoch_line(time, fractional_second)
        lines = written_lines(RinexObsWriter, header()) do writer
            write_epoch!(writer, ObsEpoch(time, SatObs[]; fractional_second))
        end
        only(filter(startswith(">"), lines))
    end
    # Rounding to the seven decimals of the field carries into the minute.
    @test startswith(
        epoch_line(DateTime(2020, 1, 1, 0, 0, 59, 999), 0.00099999999),
        "> 2020 01 01 00 01  0.0000000",
    )
    @test startswith(
        epoch_line(DateTime(2020, 12, 31, 23, 59, 59, 999), 0.00099999999),
        "> 2021 01 01 00 00  0.0000000",
    )
    @test startswith(
        epoch_line(DateTime(2020, 1, 1, 0, 0, 59, 999), 0.0009999),
        "> 2020 01 01 00 00 59.9999999",
    )
    # A remainder a hair below zero borrows from the minute before, and a
    # negative zero is written as zero.
    @test startswith(
        epoch_line(DateTime(2020, 1, 1, 0, 1, 0), -1.0e-4),
        "> 2020 01 01 00 00 59.9999000",
    )
    @test startswith(
        epoch_line(DateTime(2020, 1, 1, 0, 1, 0), -1.0e-19),
        "> 2020 01 01 00 01  0.0000000",
    )
    # The fraction is what lies below the milliseconds of the DateTime.
    @test_throws ArgumentError ObsEpoch(DateTime(2020), SatObs[]; fractional_second = 0.001)
    @test_throws ArgumentError ObsEpoch(DateTime(2020), SatObs[]; fractional_second = -0.5)
    # The time of the first observation is carried the same way.
    lines = written_lines(RinexObsWriter, header()) do writer
        write_epoch!(
            writer,
            ObsEpoch(
                DateTime(2020, 1, 1, 0, 0, 59, 999),
                SatObs[];
                fractional_second = 0.00099999999,
            ),
        )
    end
    @test content(only(filter(l -> label(l) == "TIME OF FIRST OBS", lines))) ==
          "  2020     1     1     0     1    0.0000000     GPS"
end

@testset "a system and a code are declared once" begin
    @test_throws ArgumentError RinexObsWriter(
        IOBuffer(),
        RinexObsHeader(obs_codes = ['G' => ["C1C"], 'G' => ["L1C"]]),
    )
    @test_throws ArgumentError RinexObsWriter(
        IOBuffer(),
        RinexObsHeader(obs_codes = ['G' => ["C1C", "L1C", "C1C"]]),
    )
    @test RinexObsWriter(
        IOBuffer(),
        RinexObsHeader(obs_codes = ['G' => ["C1C"], 'E' => ["C1C"]]),
    ) isa RinexObsWriter
end

@testset "a clock offset needs the RCV CLOCK OFFS APPL record" begin
    epoch = ObsEpoch(DateTime(2020, 1, 1), SatObs[]; clock_offset = -1.0e-4)
    io = IOBuffer()
    writer = RinexObsWriter(io, RinexObsHeader(obs_codes = ['G' => ["C1C"]]))
    write_epoch!(writer, ObsEpoch(DateTime(2020, 1, 1), SatObs[]))
    written = position(io)
    @test_throws ArgumentError write_epoch!(writer, epoch)
    @test position(io) == written
    for applied in (false, true)
        header =
            RinexObsHeader(obs_codes = ['G' => ["C1C"]], clock_offset_applied = applied)
        @test isnothing(write_epoch!(RinexObsWriter(IOBuffer(), header), epoch))
    end
end

@testset "GLONASS slots and code-phase biases" begin
    header = RinexObsHeader(
        obs_codes = ['R' => ["C1C", "L1C"]],
        glonass_slots = [
            prn => channel for
            (prn, channel) in zip(1:10, [1, -4, 5, 6, 1, -4, 5, 6, -2, -7])
        ],
        glonass_code_phase_biases = (-10.0, -10.123, -10.432, -10.634),
    )
    epoch = ObsEpoch(DateTime(2020, 1, 1), [SatObs(header, 'R', 2, "C1C" => 2.0e7)])
    lines = written_lines(w -> write_epoch!(w, epoch), RinexObsWriter, header)
    slots = filter(l -> label(l) == "GLONASS SLOT / FRQ #", lines)
    @test content.(slots) == [
        " 10 R01  1 R02 -4 R03  5 R04  6 R05  1 R06 -4 R07  5 R08  6",
        "    R09 -2 R10 -7",
    ]
    @test content(only(filter(l -> label(l) == "GLONASS COD/PHS/BIS", lines))) ==
          " C1C  -10.000 C1P  -10.123 C2C  -10.432 C2P  -10.634"

    # Unknown biases leave the mandatory record blank, and the slot record
    # is written for a file without GLONASS too.
    lines = written_lines(
        w -> nothing,
        RinexObsWriter,
        RinexObsHeader(obs_codes = ['G' => ["C1C"]]),
    )
    @test content(only(filter(l -> label(l) == "GLONASS SLOT / FRQ #", lines))) == "  0"
    @test content(only(filter(l -> label(l) == "GLONASS COD/PHS/BIS", lines))) == ""

    # A GLONASS satellite without a frequency channel cannot be interpreted.
    unknown = ObsEpoch(DateTime(2020, 1, 1), [SatObs(header, 'R', 24, "C1C" => 2.0e7)])
    @test_throws ArgumentError write_epoch!(RinexObsWriter(IOBuffer(), header), unknown)
    # And the list keeps to its fields.
    slots(list) = RinexObsWriter(
        IOBuffer(),
        RinexObsHeader(obs_codes = ['R' => ["C1C"]], glonass_slots = list),
    )
    @test slots([1 => -7, 2 => 6]) isa RinexObsWriter
    @test_throws ArgumentError slots([1 => 7])
    @test_throws ArgumentError slots([1 => -8])
    @test_throws ArgumentError slots([100 => 0])
    @test_throws ArgumentError slots([1 => 0, 1 => 1])
    @test_throws ArgumentError RinexObsWriter(
        IOBuffer(),
        RinexObsHeader(
            obs_codes = ['R' => ["C1C"]],
            glonass_code_phase_biases = (1.0e5, 0.0, 0.0, 0.0),
        ),
    )
end
