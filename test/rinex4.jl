# What RINEX 4.02 changed, checked against the examples of its own tables.

# (record, its lines as the spec prints them)
const SPEC_CNAV_RECORDS = [
    (
        GPSCNAVEphemeris(;
            prn = 4,
            toc = DateTime(2019, 3, 14, 3, 30, 0),
            af0 = 1.330042141490e-04,
            af1 = 7.226219622680e-12,
            af2 = 0.000000000000e+00,
            adot = 2.001762390137e-03,
            crs = 6.914062500000e-01,
            deltan0 = 4.625906973308e-09,
            m0 = 1.887277537485e+00,
            cuc = 1.024454832077e-08,
            e = 3.348654136062e-04,
            cus = 8.376315236092e-06,
            sqrt_a0 = 5.153800325291e+03,
            top = 2.412000000000e+05,
            cic = -4.656612873077e-09,
            omega0 = 5.171544951605e-01,
            cis = 2.328306436539e-08,
            i0 = 9.601927657114e-01,
            crc = 2.174140625000e+02,
            omega = -1.737767543851e+00,
            omegadot = -8.034028170143e-09,
            idot = -2.950122884460e-10,
            deltan0_dot = -1.312310522376e-14,
            urai_ned0 = -2,
            urai_ned1 = 2,
            urai_ed = 0,
            sv_health = 7,
            tgd = -8.789356797934e-09,
            urai_ned2 = 5,
            isc_l1ca = -5.820766091347e-10,
            isc_l2c = -6.606569513679e-09,
            isc_l5i5 = -1.178705133498e-08,
            isc_l5q5 = -1.178705133498e-08,
            transmission_time = 3.558540000000e+05,
            week_op = 2044,
        ),
        [
            "> EPH G04 CNAV",
            "G04 2019 03 14 03 30 00 1.330042141490e-04 7.226219622680e-12 0.000000000000e+00",
            "     2.001762390137e-03 6.914062500000e-01 4.625906973308e-09 1.887277537485e+00",
            "     1.024454832077e-08 3.348654136062e-04 8.376315236092e-06 5.153800325291e+03",
            "     2.412000000000e+05-4.656612873077e-09 5.171544951605e-01 2.328306436539e-08",
            "     9.601927657114e-01 2.174140625000e+02-1.737767543851e+00-8.034028170143e-09",
            "    -2.950122884460e-10-1.312310522376e-14-2.000000000000e+00 2.000000000000e+00",
            "     0.000000000000e+00 7.000000000000e+00-8.789356797934e-09 5.000000000000e+00",
            "    -5.820766091347e-10-6.606569513679e-09-1.178705133498e-08-1.178705133498e-08",
            "     3.558540000000e+05 2.044000000000e+03",
        ],
    ),
    (
        GPSCNAV2Ephemeris(;
            prn = 4,
            toc = DateTime(2019, 3, 14, 3, 30, 0),
            af0 = 1.330042141490e-04,
            af1 = 7.226219622680e-12,
            af2 = 0.000000000000e+00,
            adot = 2.001762390137e-03,
            crs = 6.914062500000e-01,
            deltan0 = 4.625906973308e-09,
            m0 = 1.887277537485e+00,
            cuc = 1.024454832077e-08,
            e = 3.348654136062e-04,
            cus = 8.376315236092e-06,
            sqrt_a0 = 5.153800325291e+03,
            top = 2.412000000000e+05,
            cic = -4.656612873077e-09,
            omega0 = 5.171544951605e-01,
            cis = 2.328306436539e-08,
            i0 = 9.601927657114e-01,
            crc = 2.174140625000e+02,
            omega = -1.737767543851e+00,
            omegadot = -8.034028170143e-09,
            idot = -2.950122884460e-10,
            deltan0_dot = -1.312310522376e-14,
            urai_ned0 = -2,
            urai_ned1 = 2,
            urai_ed = 0,
            sv_health = 1,
            tgd = -8.789356797934e-09,
            urai_ned2 = 5,
            isc_l1ca = -5.820766091347e-10,
            isc_l2c = -6.606569513679e-09,
            isc_l5i5 = -1.178705133498e-08,
            isc_l5q5 = -1.178705133498e-08,
            isc_l1cd = -3.492459654808e-10,
            isc_l1cp = -7.858034223318e-10,
            transmission_time = 3.550860000000e+05,
            week_op = 2044,
        ),
        [
            "> EPH G04 CNV2",
            "G04 2019 03 14 03 30 00 1.330042141490e-04 7.226219622680e-12 0.000000000000e+00",
            "     2.001762390137e-03 6.914062500000e-01 4.625906973308e-09 1.887277537485e+00",
            "     1.024454832077e-08 3.348654136062e-04 8.376315236092e-06 5.153800325291e+03",
            "     2.412000000000e+05-4.656612873077e-09 5.171544951605e-01 2.328306436539e-08",
            "     9.601927657114e-01 2.174140625000e+02-1.737767543851e+00-8.034028170143e-09",
            "    -2.950122884460e-10-1.312310522376e-14-2.000000000000e+00 2.000000000000e+00",
            "     0.000000000000e+00 1.000000000000e+00-8.789356797934e-09 5.000000000000e+00",
            "    -5.820766091347e-10-6.606569513679e-09-1.178705133498e-08-1.178705133498e-08",
            "    -3.492459654808e-10-7.858034223318e-10",
            "     3.550860000000e+05 2.044000000000e+03",
        ],
    ),
    (
        BeiDouCNAV1Ephemeris(;
            prn = 20,
            toc = DateTime(2021, 7, 5, 22, 0, 0),
            af0 = -8.537324611098e-04,
            af1 = 1.167599350538e-11,
            af2 = 0.000000000000e+00,
            adot = -3.525733947754e-03,
            crs = 1.960937500000e+00,
            deltan0 = 3.931056601429e-09,
            m0 = -2.980266083268e+00,
            cuc = 7.729977369308e-08,
            e = 8.434175979346e-04,
            cus = 7.596798241138e-06,
            sqrt_a0 = 5.282624978926e+03,
            toe = 1.656000000000e+05,
            cic = -4.190951585770e-08,
            omega0 = -2.772741033988e+00,
            cis = -2.514570951462e-08,
            i0 = 9.666057809078e-01,
            crc = 2.101328125000e+02,
            omega = -6.122205141961e-01,
            omegadot = -6.644205329250e-09,
            idot = 4.784127849557e-10,
            deltan0_dot = 2.655139894109e-14,
            sat_type = 3,
            top = 1.656000000000e+05,
            sisai_oe = 0,
            sisai_ocb = -4,
            sisai_oc1 = -1,
            sisai_oc2 = -1,
            isc_b1cd = -3.492459654808e-10,
            tgd_b1cp = 2.328306436539e-08,
            tgd_b2ap = -2.968590706587e-09,
            sismai = -1,
            sv_health = 0,
            integrity_flags = 0,
            iodc = 18,
            transmission_time = 1.656000000000e+05,
            iode = 18,
        ),
        [
            "> EPH C20 CNV1",
            "C20 2021 07 05 22 00 00-8.537324611098e-04 1.167599350538e-11 0.000000000000e+00",
            "    -3.525733947754e-03 1.960937500000e+00 3.931056601429e-09-2.980266083268e+00",
            "     7.729977369308e-08 8.434175979346e-04 7.596798241138e-06 5.282624978926e+03",
            "     1.656000000000e+05-4.190951585770e-08-2.772741033988e+00-2.514570951462e-08",
            "     9.666057809078e-01 2.101328125000e+02-6.122205141961e-01-6.644205329250e-09",
            "     4.784127849557e-10 2.655139894109e-14 3.000000000000e+00 1.656000000000e+05",
            "     0.000000000000e+00-4.000000000000e+00-1.000000000000e+00-1.000000000000e+00",
            "    -3.492459654808e-10                    2.328306436539e-08-2.968590706587e-09",
            "    -1.000000000000e+00 0.000000000000e+00 0.000000000000e+00 1.800000000000e+01",
            "     1.656000000000e+05                                       1.800000000000e+01",
        ],
    ),
    (
        BeiDouCNAV2Ephemeris(;
            prn = 20,
            toc = DateTime(2021, 7, 5, 23, 0, 0),
            af0 = -8.536910172552e-04,
            af1 = 1.159872198286e-11,
            af2 = 0.000000000000e+00,
            adot = -4.044532775879e-03,
            crs = 1.300781250000e+00,
            deltan0 = 3.943199964392e-09,
            m0 = -2.492861436039e+00,
            cuc = 0.000000000000e+00,
            e = 8.432919275947e-04,
            cus = 7.565133273602e-06,
            sqrt_a0 = 5.282623812254e+03,
            toe = 1.692000000000e+05,
            cic = -4.656612873077e-08,
            omega0 = -2.772764954893e+00,
            cis = -3.632158041000e-08,
            i0 = 9.666074588748e-01,
            crc = 2.102968750000e+02,
            omega = -6.120578881764e-01,
            omegadot = -6.652598536003e-09,
            idot = 4.810914679621e-10,
            deltan0_dot = 2.790294798407e-14,
            sat_type = 3,
            top = 1.692000000000e+05,
            sisai_oe = 0,
            sisai_ocb = -5,
            sisai_oc1 = -1,
            sisai_oc2 = -1,
            isc_b2ad = -2.502929419279e-09,
            tgd_b1cp = 2.328306436539e-08,
            tgd_b2ap = -2.968590706587e-09,
            sismai = 15,
            sv_health = 0,
            integrity_flags = 0,
            iodc = 19,
            transmission_time = 1.692000000000e+05,
            iode = 19,
        ),
        [
            "> EPH C20 CNV2",
            "C20 2021 07 05 23 00 00-8.536910172552e-04 1.159872198286e-11 0.000000000000e+00",
            "    -4.044532775879e-03 1.300781250000e+00 3.943199964392e-09-2.492861436039e+00",
            "     0.000000000000e+00 8.432919275947e-04 7.565133273602e-06 5.282623812254e+03",
            "     1.692000000000e+05-4.656612873077e-08-2.772764954893e+00-3.632158041000e-08",
            "     9.666074588748e-01 2.102968750000e+02-6.120578881764e-01-6.652598536003e-09",
            "     4.810914679621e-10 2.790294798407e-14 3.000000000000e+00 1.692000000000e+05",
            "     0.000000000000e+00-5.000000000000e+00-1.000000000000e+00-1.000000000000e+00",
            "                       -2.502929419279e-09 2.328306436539e-08-2.968590706587e-09",
            "     1.500000000000e+01 0.000000000000e+00 0.000000000000e+00 1.900000000000e+01",
            "     1.692000000000e+05                                       1.900000000000e+01",
        ],
    ),
    (
        BeiDouCNAV3Ephemeris(;
            prn = 20,
            toc = DateTime(2021, 7, 5, 0, 0, 0),
            af0 = -8.546562166885e-04,
            af1 = 1.154543127768e-11,
            af2 = 0.000000000000e+00,
            adot = -2.965450286865e-03,
            crs = -6.914062500000e-01,
            deltan0 = 4.088206004475e-09,
            m0 = -1.129589146916e+00,
            cuc = -6.891787052155e-08,
            e = 8.444703416899e-04,
            cus = 6.626360118389e-06,
            sqrt_a0 = 5.282619899994e+03,
            toe = 8.640000000000e+04,
            cic = 3.725290298462e-08,
            omega0 = -2.772205880999e+00,
            cis = 0.000000000000e+00,
            i0 = 9.665752168918e-01,
            crc = 2.300390625000e+02,
            omega = -6.230324874839e-01,
            omegadot = -6.829570193298e-09,
            idot = 3.953736117551e-10,
            deltan0_dot = 2.727077181880e-14,
            sat_type = 3,
            top = 8.640000000000e+04,
            sisai_oe = 0,
            sisai_ocb = -5,
            sisai_oc1 = 0,
            sisai_oc2 = -1,
            sismai = 15,
            sv_health = 0,
            integrity_flags = 0,
            tgd_b2bi = -1.746229827404e-09,
            transmission_time = 8.640000000000e+04,
        ),
        [
            "> EPH C20 CNV3",
            "C20 2021 07 05 00 00 00-8.546562166885e-04 1.154543127768e-11 0.000000000000e+00",
            "    -2.965450286865e-03-6.914062500000e-01 4.088206004475e-09-1.129589146916e+00",
            "    -6.891787052155e-08 8.444703416899e-04 6.626360118389e-06 5.282619899994e+03",
            "     8.640000000000e+04 3.725290298462e-08-2.772205880999e+00 0.000000000000e+00",
            "     9.665752168918e-01 2.300390625000e+02-6.230324874839e-01-6.829570193298e-09",
            "     3.953736117551e-10 2.727077181880e-14 3.000000000000e+00 8.640000000000e+04",
            "     0.000000000000e+00-5.000000000000e+00 0.000000000000e+00-1.000000000000e+00",
            "     1.500000000000e+01 0.000000000000e+00 0.000000000000e+00-1.746229827404e-09",
            "     8.640000000000e+04",
        ],
    ),
]

# The spec prints the exponents in lowercase, which it allows next to the "E" written here.
as_written(line) = replace(line, r"(?<=\d)e(?=[+-]\d\d)" => "E")

function written_body(f; header = RinexNavHeader(leap_seconds = 18), keywords...)
    body_lines(written_lines(f, RinexNavWriter, header; version = 4.02, keywords...))
end

@testset "the CNAV records of the RINEX 4.02 examples" begin
    # Tables A12 and A27, field by field.
    @test length(SPEC_CNAV_RECORDS) == 5
    for (eph, expected) in SPEC_CNAV_RECORDS
        body = written_body() do writer
            @test write_ephemeris!(writer, eph)
            @test !write_ephemeris!(writer, eph)
        end
        @test body == as_written.(expected)
        # RINEX 3.05 has no record for it, and says so before writing anything.
        legacy = RinexNavWriter(IOBuffer(); version = 3.05)
        @test_throws ArgumentError write_ephemeris!(legacy, eph)
        @test !header_written(legacy)
    end
    # The optional flags of a GPS record take the field behind the week.
    cnav = first(first(SPEC_CNAV_RECORDS))
    body = written_body(w -> write_ephemeris!(w, modify(cnav; flags = 5)))
    @test body[end] == "     3.558540000000E+05 2.044000000000E+03 5.000000000000E+00"
end

@testset "a CNAV record of the same data is written once" begin
    cnav, cnav2, cnav1 = first.(SPEC_CNAV_RECORDS[1:3])
    body = written_body() do writer
        @test write_ephemeris!(writer, cnav)
        # L5 and L2C broadcast the same message, at other times.
        @test !write_ephemeris!(writer, modify(cnav; transmission_time = 1.0))
        @test write_ephemeris!(writer, modify(cnav; sv_health = 0))
        # Another message of the same satellite is another record.
        @test write_ephemeris!(writer, cnav2)
        # Section 5.4.6: of a B-CNAV message only a new toc makes one.
        @test write_ephemeris!(writer, cnav1)
        @test !write_ephemeris!(writer, modify(cnav1; top = 0.0, sisai_oc1 = 3))
        @test write_ephemeris!(writer, modify(cnav1; toc = cnav1.toc + Hour(1)))
    end
    @test count(startswith("> EPH"), body) == 5
end

@testset "contents a source changed back to are written again" begin
    flags(flag, hour; prn = 1) = NeQuickGIonosphere(;
        prn,
        transmission_epoch = DateTime(2020, 1, 1, hour),
        coefficients = (1, 2, 3),
        disturbance_flags = flag,
    )
    cnav = first(SPEC_CNAV_RECORDS[1])
    alert(raised) = modify(cnav; flags = raised ? 4 : 0)
    body = written_body() do writer
        ionosphere(flag, hour; prn = 1) = write_system_message!(
            writer,
            flags(flag, hour; prn);
            source = (:GalileoE1B, prn),
        )
        # A disturbance that ends: E02 is behind E01, and adds nothing to either change.
        @test ionosphere(0, 0)
        @test !ionosphere(0, 0; prn = 2)
        @test ionosphere(1, 1)
        @test !ionosphere(0, 1; prn = 2)
        @test !ionosphere(1, 2; prn = 2)
        @test ionosphere(0, 3)
        @test !ionosphere(1, 3; prn = 2)
        @test !ionosphere(0, 4; prn = 2)
        @test !ionosphere(0, 5)
        # The same of an ephemeris, whose two signals may disagree for good.
        l5(raised) = write_ephemeris!(writer, alert(raised); source = (:GPSL5I, 4))
        l2c(raised) = write_ephemeris!(writer, alert(raised); source = (:GPSL2CM, 4))
        @test l5(false)
        @test l5(true)
        @test !l2c(false)
        @test !any(_ -> l5(true) || l2c(false), 1:3)
        @test l5(false)
        @test !l5(false)
        # Without a source it cannot be told from a decoder that is behind.
        @test !write_ephemeris!(writer, alert(true))
    end
    @test count(startswith("> ION"), body) == 3
    @test count(startswith("> EPH"), body) == 3
end

@testset "a RINEX 4.02 record names its message" begin
    body = written_body() do writer
        write_ephemeris!(writer, gps_eph)
        write_ephemeris!(writer, gal_eph)
        write_ephemeris!(
            writer,
            modify(gal_eph; data_sources = galileo_data_sources(; fnav_e5a = true)),
        )
        # D2 is the message of the GEO satellites, C01-C05 and C59-C63.
        foreach(
            prn -> write_ephemeris!(writer, modify(bds_eph; prn)),
            (5, 6, 21, 58, 59, 63),
        )
    end
    # A message shorter than its four columns is filled with blanks.
    @test "> EPH C05 D2  " in body
    @test rstrip.(filter(startswith('>'), body)) == [
        "> EPH G13 LNAV",
        "> EPH E03 INAV",
        "> EPH E03 FNAV",
        "> EPH C05 D2",
        "> EPH C06 D1",
        "> EPH C21 D1",
        "> EPH C58 D1",
        "> EPH C59 D2",
        "> EPH C63 D2",
    ]
    # The rest of a record is that of RINEX 3.05.
    legacy = body_lines(
        written_lines(w -> write_ephemeris!(w, gps_eph), RinexNavWriter; version = 3.05),
    )
    @test body[2:9] == legacy
    # A type of its own has to name its message for RINEX 4, not for 3.05.
    struct_without_message = (; prn = 1, toc = gps_eph.toc)
    @test_throws ArgumentError RINEXParser.navigation_message_type(struct_without_message)
    @test RINEXParser.first_version(struct_without_message) == 3.05
end

@testset "the system messages of the RINEX 4.02 examples" begin
    # Table A41, one of each kind this package writes.
    offset(; kwargs...) = SystemTimeOffset(; kwargs...)
    examples = [
        offset(;
            satellite_system = 'E',
            message_type = "IFNV",
            type = "GAUT",
            reference_epoch = DateTime(2020, 9, 15),
            transmission_time = 1.735e5,
            a0 = -1.862645149231e-09,
            a1 = 0.0,
        ) => """
        > STO E   IFNV
            2020 09 15 00 00 00 GAUT                                  UTCGAL
             1.735000000000e+05-1.862645149231e-09 0.000000000000e+00 0.000000000000e+00""",
        offset(;
            satellite_system = 'G',
            prn = 24,
            message_type = "CNVX",
            type = "GPUT",
            reference_epoch = DateTime(2020, 9, 18, 19, 56, 48),
            transmission_time = 2.53224e5,
            a0 = 9.895302355289e-10,
            a1 = -1.154631945610e-14,
        ) => """
        > STO G24 CNVX
            2020 09 18 19 56 48 GPUT                                  UTC(USNO)
             2.532240000000e+05 9.895302355289e-10-1.154631945610e-14 0.000000000000e+00""",
        offset(;
            satellite_system = 'C',
            prn = 46,
            message_type = "CNVX",
            type = "BDGP",
            reference_epoch = DateTime(2021, 7, 5, 0, 20, 0),
            transmission_time = 8.865e4,
            a0 = -3.181048668921e-08,
            a1 = 2.176037128265e-14,
            a2 = 2.134523027081e-19,
        ) => """
        > STO C46 CNVX
            2021 07 05 00 20 00 BDGP
             8.865000000000e+04-3.181048668921e-08 2.176037128265e-14 2.134523027081e-19""",
        EarthOrientation(;
            satellite_system = 'G',
            prn = 24,
            message_type = "CNVX",
            reference_epoch = DateTime(2020, 9, 18, 19, 56, 48),
            transmission_time = 2.53248e5,
            xp = (2.070846557617e-01, -2.679824829102e-04, 0.0),
            yp = (3.392457962036e-01, -1.400947570801e-03, 0.0),
            dut1 = (-1.759799122810e-01, -7.975101470947e-05, 0.0),
        ) => """
        > EOP G24 CNVX
            2020 09 18 19 56 48 2.070846557617e-01-2.679824829102e-04 0.000000000000e+00
                                3.392457962036e-01-1.400947570801e-03 0.000000000000e+00
             2.532480000000e+05-1.759799122810e-01-7.975101470947e-05 0.000000000000e+00""",
        KlobucharIonosphere(;
            satellite_system = 'G',
            prn = 14,
            message_type = "CNVX",
            transmission_epoch = DateTime(2021, 7, 5, 23, 30, 42),
            alpha = (
                7.450580596924e-09,
                2.235174179077e-08,
                -5.960464477539e-08,
                -1.192092895508e-07,
            ),
            beta = (9.216e4, 1.31072e5, -6.5536e4, -5.24288e5),
        ) => """
        > ION G14 CNVX
            2021 07 05 23 30 42 7.450580596924e-09 2.235174179077e-08-5.960464477539e-08
            -1.192092895508e-07 9.216000000000e+04 1.310720000000e+05-6.553600000000e+04
            -5.242880000000e+05""",
        NeQuickGIonosphere(;
            prn = 13,
            transmission_epoch = DateTime(2021, 7, 5, 0, 11, 4),
            coefficients = (5.45e1, 3.59375e-1, 1.358032226562e-02),
            disturbance_flags = 0,
        ) => """
        > ION E13 IFNV
            2021 07 05 00 11 04 5.450000000000e+01 3.593750000000e-01 1.358032226562e-02
             0.000000000000e+00""",
    ]
    for (message, expected) in examples
        body = written_body() do writer
            @test write_system_message!(writer, message)
            @test !write_system_message!(writer, message)
        end
        @test body == as_written.(split(expected, '\n'))
    end
    # The spec has no example of BDGIM: three coefficients, four and two.
    bdgim = BDGIMIonosphere(;
        prn = 20,
        transmission_epoch = DateTime(2021, 7, 5),
        coefficients = ntuple(Float64, 9),
    )
    body = written_body(w -> write_system_message!(w, bdgim))
    @test body[1] == "> ION C20 CNVX"
    @test parse.(Float64, split(body[2])[7:9]) == 1:3
    @test orbit_values(body, 3:3) == 4:7
    @test parse.(Float64, split(body[4])) == 8:9
    # A subtype follows the message in its own field, `1X,A4`.
    qzss = KlobucharIonosphere(;
        satellite_system = 'J',
        message_type = "CNVX",
        region = "WIDE",
        transmission_epoch = DateTime(2021, 7, 5),
        alpha = (0, 0, 0, 0),
        beta = (0, 0, 0, 0),
    )
    @test written_body(w -> write_system_message!(w, qzss))[1] == "> ION J   CNVX WIDE"
    # The SBAS and UTC names each take 18 columns.
    sbas = offset(;
        satellite_system = 'S',
        message_type = "SBAS",
        type = "SBUT",
        sbas_id = "EGNOS",
        utc_id = "UTC(OP)",
        reference_epoch = DateTime(2021, 7, 5),
        transmission_time = 0,
        a0 = 0,
        a1 = 0,
    )
    line = written_body(w -> write_system_message!(w, sbas))[2]
    @test (line[25:28], line[44:48], line[63:end]) == ("SBUT", "EGNOS", "UTC(OP)")
end

@testset "a system message is checked, and written once for a system" begin
    klobuchar(; satellite_system = 'G', message_type = "LNAV", kwargs...) =
        KlobucharIonosphere(;
            satellite_system,
            message_type,
            transmission_epoch = DateTime(2020, 1, 1, 2),
            alpha = (1e-8, 0, 0, 0),
            beta = (9e4, 0, 0, 0),
            kwargs...,
        )
    offset(; kwargs...) = SystemTimeOffset(;
        satellite_system = 'G',
        message_type = "LNAV",
        type = "GPUT",
        reference_epoch = DateTime(2020, 1, 1),
        transmission_time = 0,
        a0 = 0,
        a1 = 0,
        kwargs...,
    )
    body = written_body() do writer
        @test write_system_message!(writer, klobuchar(; prn = 1))
        # Section 5.4.1: the same values from another satellite or later are not
        # repeated, those of another message are.
        later = DateTime(2020, 1, 1, 3)
        @test !write_system_message!(
            writer,
            klobuchar(; prn = 2, transmission_epoch = later),
        )
        @test write_system_message!(writer, klobuchar(; message_type = "CNVX"))
        @test write_system_message!(writer, klobuchar(; alpha = (2e-8, 0, 0, 0)))
    end
    @test count(startswith("> ION"), body) == 3

    @test_throws ArgumentError klobuchar(; message_type = "CNAV")
    @test_throws ArgumentError klobuchar(; satellite_system = 'C', message_type = "CNVX")
    @test_throws ArgumentError klobuchar(; region = "WIDE")
    @test_throws ArgumentError klobuchar(; satellite_system = 'J', message_type = "CNVX")
    @test_throws ArgumentError klobuchar(; prn = 100)
    @test_throws ArgumentError offset(; type = "UTGP")
    @test_throws ArgumentError offset(; type = "SBUT", utc_id = "UTC(OP)")
    @test_throws ArgumentError offset(; satellite_system = 'I', type = "IRUT")
    @test_throws ArgumentError offset(; type = "GAGP", utc_id = "UTCGAL")
    @test_throws ArgumentError offset(; utc_id = "UTC(BIPM)")
    @test_throws ArgumentError offset(; type = "SBUT", utc_id = "UTC(OP)", sbas_id = "X")
    @test_throws ArgumentError NeQuickGIonosphere(;
        transmission_epoch = DateTime(2020),
        coefficients = (1, 2, 3),
        disturbance_flags = 32,
    )
    orientation(satellite_system, message_type) = EarthOrientation(;
        satellite_system,
        message_type,
        reference_epoch = DateTime(2020),
        transmission_time = 0,
        xp = (0, 0, 0),
        yp = (0, 0, 0),
        dut1 = (0, 0, 0),
    )
    for (satellite_system, message_type) in
        (('E', "IFNV"), ('S', "SBAS"), ('G', "LNAV"), ('C', "D1D2"), ('R', "FDMA"))
        @test_throws ArgumentError orientation(satellite_system, message_type)
    end
    @test orientation('I', "LNAV") isa EarthOrientation

    # A 3.05 file has them in its header, and a pinned file its own system's only.
    legacy = RinexNavWriter(IOBuffer(); version = 3.05)
    @test_throws ArgumentError write_system_message!(legacy, klobuchar())
    pinned = RinexNavWriter(IOBuffer(), RinexNavHeader(satellite_system = 'E'))
    @test_throws ArgumentError write_system_message!(pinned, klobuchar())
    # A value that does not fit is rejected or skipped as an ephemeris's.
    bad = klobuchar(; prn = 1, alpha = (NaN, 0, 0, 0))
    @test_throws ArgumentError write_system_message!(RinexNavWriter(IOBuffer()), bad)
    skipping = RinexNavWriter(IOBuffer(); overflow = :skip)
    @test !(@test_logs (:warn, r"ION record of G01 is NaN") write_system_message!(
        skipping,
        bad,
    ))
    @test !header_written(skipping)
    @test_throws ArgumentError write_system_message!(
        skipping,
        klobuchar(; transmission_epoch = DateTime(2020, 1, 1, 0, 0, 0, 500)),
    )

    # A file of system messages alone is named after the broadcast of the first.
    mktempdir() do directory
        writer = RinexNavWriter(RinexDirectory(directory))
        # 2020-01-01 is a Wednesday, and the week starts on 2019-12-29.
        write_system_message!(writer, offset(; transmission_time = 4 * 86400 + 3600))
        close(writer)
        @test basename(file_path(writer)) == "UNKN00XXX_R_20200020100_00U_MN.rnx"
    end
end

@testset "the header of a RINEX 4.02 navigation file" begin
    header = RinexNavHeader(;
        receiver_number = "42",
        receiver_type = "GNSSReceiver.jl",
        receiver_version = "8.0.0",
        doi = "https://doi.org/10.1000/1",
        license = ["CC BY 4.0", "https://creativecommons.org/licenses/by/4.0/"],
        station_information = ["https://example.org/ROOF00DEU"],
        # BDT leap seconds, which RINEX 4 has no identifier for: 4 s are 18 s of GPS
        # time, BDT week 573 is GPS week 1929, and BDS's day 6 is GPS's day 7.
        leap_seconds = LeapSeconds(
            4;
            future_count = 4,
            week = 573,
            day = 6,
            time_system = "BDT",
        ),
    )
    lines = written_lines(w -> nothing, RinexNavWriter, header; version = 4.02)
    @test content(lines[1]) == "     4.02           N: GNSS NAV DATA    M: Mixed"
    @test label.(lines) == [
        "RINEX VERSION / TYPE",
        "PGM / RUN BY / DATE",
        "REC # / TYPE / VERS",
        "DOI",
        "LICENSE OF USE",
        "LICENSE OF USE",
        "STATION INFORMATION",
        "LEAP SECONDS",
        "END OF HEADER",
    ]
    @test content(lines[3]) == rpad("42", 20) * rpad("GNSSReceiver.jl", 20) * "8.0.0"
    @test content(lines[8]) == "    18    18  1929     7"
    # The count alone converts too.
    lines = written_lines(
        w -> nothing,
        RinexNavWriter,
        RinexNavHeader(leap_seconds = LeapSeconds(4; time_system = "BDT"));
        version = 4.02,
    )
    @test content(lines[3]) == "    18"
    # The record is compulsory, so a file without it says so; one of 3.05 need not.
    @test_logs (:warn, r"without the LEAP SECONDS record") close(RinexNavWriter(IOBuffer()))
    @test_logs close(RinexNavWriter(IOBuffer(); version = 3.05))

    # What one version has no record for is rejected, not dropped.
    rejects(version; kwargs...) = @test_throws ArgumentError RinexNavWriter(
        IOBuffer(),
        RinexNavHeader(; kwargs...);
        version,
    )
    rejects(4.02; ionospheric_corrections = [IonosphericCorrection("GAL", (1.0, 0.0, 0.0))])
    rejects(4.02; time_system_corrections = [TimeSystemCorrection("GPUT", 0, 0, 0, 0)])
    rejects(3.05; receiver_type = "GNSSReceiver.jl")
    rejects(3.05; doi = "https://doi.org/10.1000/1")
    rejects(3.05; license = ["CC BY 4.0"])
    rejects(4.02; doi = "x"^61)
    writer = RinexNavWriter(IOBuffer())
    @test_throws ArgumentError set_header!(
        writer;
        time_system_corrections = [TimeSystemCorrection("GPUT", 0, 0, 0, 0)],
    )
end

@testset "the version is 4.02 unless 3.05 is asked for" begin
    obs = RinexObsHeader(obs_codes = ['G' => ["C1C"]])
    @test RinexObsWriter(IOBuffer(), obs).version == 4.02
    @test RinexNavWriter(IOBuffer()).version == 4.02
    @test RinexNavWriter(IOBuffer(); version = 3.05).version == 3.05
    for version in (2.11, 3.04, 4.0, 5)
        @test_throws ArgumentError RinexObsWriter(IOBuffer(), obs; version)
        @test_throws ArgumentError RinexNavWriter(IOBuffer(); version)
    end
end

@testset "the observation file of RINEX 4.02" begin
    header = RinexObsHeader(;
        obs_codes = ['G' => ["C1C", "L1C", "L2S"], 'R' => ["C1C"]],
        phase_shifts = [PhaseShift('G', "L2S", -0.25)],
        glonass_code_phase_biases = (1.0, 2.0, 3.0, 4.0),
        doi = "https://doi.org/10.1000/1",
        leap_seconds = 18,
    )
    lines = written_lines(w -> nothing, RinexObsWriter, header; version = 4.02)
    @test content(lines[1]) == "     4.02           OBSERVATION DATA    M: Mixed"
    # The two deprecated records are left out, the GLONASS slots still mandatory.
    @test !any(l -> label(l) in ("SYS / PHASE SHIFT", "GLONASS COD/PHS/BIS"), lines)
    @test any(l -> label(l) == "GLONASS SLOT / FRQ #", lines)
    @test any(l -> label(l) == "DOI", lines)
    @test_throws ArgumentError RinexObsWriter(IOBuffer(), header; version = 3.05)
    # So a phase code needs no shift stated.
    unstated = RinexObsHeader(obs_codes = ['G' => ["L2S"]])
    @test RinexObsWriter(IOBuffer(), unstated) isa RinexObsWriter
    @test_throws ArgumentError RinexObsWriter(IOBuffer(), unstated; version = 3.05)

    # The codes that differ between the versions, for each type.
    accepts(system, code, version) =
        try
            RinexObsWriter(
                IOBuffer(),
                RinexObsHeader(obs_codes = [system => [code]]);
                version,
            )
            true
        catch exception
            exception isa ArgumentError || rethrow()
            false
        end
    for (system, signal) in
        (('G', "1R"), ('G', "2R"), ('J', "1E"), ('I', "1D"), ('I', "1X"))
        for type in "CDS"
            @test accepts(system, type * signal, 4.02)
            @test !accepts(system, type * signal, 3.05)
        end
    end
    @test !accepts('J', "C1B", 4.02) && accepts('J', "C1B", 3.05)
end

@testset "an epoch to the picosecond" begin
    header = RinexObsHeader(obs_codes = ['G' => ["C1C"]], clock_offset_applied = false)
    function epoch_line(time, fractional_second; picoseconds = true, kwargs...)
        epoch = ObsEpoch(time, SatObs[]; fractional_second, kwargs...)
        write_one(writer) = write_epoch!(writer, epoch)
        only(
            body_lines(
                written_lines(
                    write_one,
                    RinexObsWriter,
                    header;
                    version = 4.02,
                    picoseconds,
                ),
            ),
        )
    end
    t = DateTime(2020, 1, 28)
    # The columns of the example record of Table 18.
    @test epoch_line(t, 12345e-12; clock_offset = -0.123456789012) ==
          "> 2020 01 28 00 00  0.0000000  0  0      -0.123456789012 12345"
    # And with the clock offset blank.
    @test epoch_line(t, 12345e-12) ==
          "> 2020 01 28 00 00  0.0000000  0  0" * " "^22 * "12345"
    # Cut, not rounded, to 0.1 µs, across the start of a minute as well.
    @test epoch_line(t, 199999e-12)[21:end] == "0.0000001  0  0" * " "^22 * "99999"
    @test epoch_line(t, -1e-12) == "> 2020 01 27 23 59 59.9999999  0  0" * " "^22 * "99999"
    # The time of the first epoch in the header is cut like it, so it is not later.
    first_time(picoseconds) = only(
        filter(
            l -> label(l) == "TIME OF FIRST OBS",
            written_lines(RinexObsWriter, header; version = 4.02, picoseconds) do writer
                write_epoch!(writer, ObsEpoch(t, SatObs[]; fractional_second = 199999e-12))
            end,
        ),
    )[31:43]
    header.time_of_first_obs = nothing
    @test first_time(true) == "    0.0000001"
    header.time_of_first_obs = nothing
    @test first_time(false) == "    0.0000002"
    # Without it the epoch is rounded and the field left off.
    @test epoch_line(t, 199999e-12; picoseconds = false) ==
          "> 2020 01 28 00 00  0.0000002  0  0"
    @test_throws ArgumentError RinexObsWriter(
        IOBuffer(),
        header;
        version = 3.05,
        picoseconds = true,
    )
end
