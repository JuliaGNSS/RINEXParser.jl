# The decoded navigation messages of GNSSDecoder, written through its
# package extension.

# GPS week 2124 (the week 10-bit `WN = 76` resolves to around mid-2020) starts on
# Sunday 2020-09-20; the reference times below are four days into it.
const GPS_WEEK = 2124
const YEAR = 2020
const GPS_TOW = 4 * 86400
const GPS_TOC = DateTime(2020, 9, 24)

# A GPS LNAV data set carrying every field the decoder's ephemeris requires,
# so `rinex_ephemeris` can be checked against hand-computed record values. The orbital
# elements are a real broadcast set (GPS PRN 5) in the units the decoder stores — angles
# already scaled from semicircles to radians — so the record values are physically
# meaningful and a unit slip shows up as an impossible orbit. The subframe 4 page 18
# ionosphere / UTC parameters are passed in only where a test needs them.
gps_lnav_data(; kwargs...) = GNSSDecoder.GPSLNAVData(;
    last_subframe_id = 3,
    integrity_status_flag = false,
    TOW = 82596,
    alert_flag = false,
    anti_spoof_flag = true,
    # Subframe 1 — clock correction and satellite status
    WN = 76,
    code_on_L2 = 1,
    # URA index 0, the 2.0 m the record below expects.
    URA_index = 0,
    sv_health = 0,
    IODC = 63,
    L2_P_data_flag = false,
    T_GD = -1.071020960808e-8,
    t_oc = GPS_TOW,
    a_f0 = -2.989266067743e-5,
    a_f1 = 1.364242052659e-12,
    a_f2 = 0.0,
    # Subframe 2 — ephemeris, part 1
    IODE_subframe2 = 63,
    C_rs = -4.49375e1,
    Δn = 5.19633e-9,           # rad/s
    M_0 = 2.79930,             # rad
    C_uc = -2.296641469002e-6,
    e = 5.172203877009e-3,
    C_us = 7.340684533119e-6,
    sqrt_A = 5.1535496521e3,
    t_oe = GPS_TOW,
    fit_interval = false,
    AODO = 0,
    # Subframe 3 — ephemeris, part 2
    C_ic = -3.166496753693e-8,
    Ω_0 = 2.91237,             # rad
    C_is = -6.705522537231e-8,
    i_0 = 0.947436,            # rad — a GPS orbit is inclined ~54°
    C_rc = 2.330625e2,
    ω = 0.577340,              # rad
    Ω_dot = -8.29275e-9,       # rad/s
    IODE_subframe3 = 63,
    IDOT = -2.23225e-10,      # rad/s
    kwargs...,
)

# The same for Galileo I/NAV, with a real Galileo orbit (semi-major axis ~29 600 km, orbits
# inclined ~56°). `WN` is the 12-bit week counted from GPS week 1024, so the record's
# GPS-aligned week is `WN + 1024`.
galileo_inav_data(; kwargs...) = GNSSDecoder.GalileoINAVData(;
    WN = GPS_WEEK - 1024,
    TOW = 82596,
    SVID = 24,
    t_0e = Float64(GPS_TOW),
    M_0 = -1.42357,            # rad
    e = 2.1998010845e-4,
    sqrt_A = 5.4406533737e3,
    Ω_0 = 1.83094,             # rad
    i_0 = 0.976274,            # rad — a Galileo orbit is inclined ~56°
    ω = -2.51837,              # rad
    i_dot = -1.75001e-10,
    Ω_dot = -5.35001e-9,
    Δn = 2.79251e-9,
    C_uc = -6.5192580223e-7,
    C_us = 8.4526836872e-6,
    C_rc = 1.4059375e2,
    C_rs = -2.28125e1,
    C_ic = 1.4901161194e-8,
    C_is = 1.4901161194e-8,
    SISA_E1_E5b = 107,
    t_0c = Float64(GPS_TOW),
    a_f0 = -5.2394117482e-4,
    a_f1 = -1.5265128291e-12,
    a_f2 = 0.0,
    IOD_nav1 = UInt(37),
    IOD_nav2 = UInt(37),
    IOD_nav3 = UInt(37),
    IOD_nav4 = UInt(37),
    E1B_SHS = GNSSDecoder.signal_ok,
    E5b_SHS = GNSSDecoder.signal_ok,
    E1B_DVS = GNSSDecoder.navigation_data_valid,
    E5b_DVS = GNSSDecoder.navigation_data_valid,
    BGD_E1_E5a = 2.7939677238e-9,
    BGD_E1_E5b = 3.4924596548e-9,
    kwargs...,
)

# A BeiDou D1 navigation data set carrying every field a record needs, with a real BDS-3
# MEO orbit (semi-major axis ~27 900 km, inclined ~55°). BeiDou counts its weeks from
# 2006-01-01, so its week 730 begins on 2019-12-29 and second 345600 — four days in — is
# 2020-01-02, which is what the record's epoch line has to say.
const BDT_WEEK = 730
const BDT_SOW = 4 * 86400
beidou_dnav_data(; kwargs...) = GNSSDecoder.BeiDouDNAVData(;
    last_subframe_id = 3,
    SOW = BDT_SOW + 65,
    WN = BDT_WEEK,
    URAI = 0,
    SatH1 = false,
    AODE = 1,
    AODC = 1,
    t_oc = BDT_SOW,
    t_oe = BDT_SOW,
    a_0 = -2.229036763310e-4,
    a_1 = 1.396483990392e-11,
    a_2 = 0.0,
    T_GD1 = -1.100000000000e-8,
    T_GD2 = -1.170000000000e-8,
    sqrt_A = 5.282622100830e3,
    e = 6.324013043195e-4,
    ω = -2.936387939148,
    Δn = 1.281847459404e-9,
    M_0 = -1.573072741952,
    Ω_0 = -2.204464371371,
    Ω_dot = -2.157608862158e-9,
    i_0 = 9.626440735042e-1,
    IDOT = -3.239297798064e-10,
    C_uc = -1.019053161144e-5,
    C_us = 6.938725709915e-6,
    C_rc = 1.755781250000e2,
    C_rs = -3.128125000000e2,
    C_ic = 1.769512891769e-7,
    C_is = -1.303851604462e-7,
    kwargs...,
)

# The orbit and clock of a record are those the message broadcast, to the bit:
# taken from GNSSDecoder's normalised ephemeris, which holds the semi-major axis
# rather than its root, they must still read as the raw fields.
function broadcast_orbit_and_clock(eph, data, epochs_and_clock)
    t_oe, t_oc, a_0, a_1, a_2, idot = epochs_and_clock
    (eph.sqrt_a, eph.e, eph.m0, eph.deltan, eph.omega0, eph.omegadot, eph.omega) ===
    (data.sqrt_A, data.e, data.M_0, data.Δn, data.Ω_0, data.Ω_dot, data.ω) &&
        (eph.i0, eph.crs, eph.crc, eph.cus, eph.cuc, eph.cis, eph.cic) ===
        (data.i_0, data.C_rs, data.C_rc, data.C_us, data.C_uc, data.C_is, data.C_ic) &&
        (eph.toe, eph.af0, eph.af1, eph.af2, eph.idot) == (t_oe, a_0, a_1, a_2, idot)
end

# A decoder state holding `data` as validated navigation data.
decoder_with(signal, prn, data) =
    GNSSDecoder.GNSSDecoderState(GNSSDecoderState(signal, prn); data, raw_data = data)

@testset "GPS LNAV ephemeris record" begin
    decoder = decoder_with(GPSL1CA(), 13, gps_lnav_data())
    # A record needs the complete ephemeris, not the time anchor positioning
    # needs as well, which this decoder has never had.
    @test !isnothing(get_broadcast_ephemeris(decoder))
    @test !has_positioning_data(decoder)
    eph = rinex_ephemeris(decoder; approximate_year = YEAR)
    @test eph isa GPSEphemeris
    @test eph.prn == 13
    d = decoder.data
    @test broadcast_orbit_and_clock(
        eph,
        d,
        (d.t_oe, d.t_oc, d.a_f0, d.a_f1, d.a_f2, d.IDOT),
    )
    # The 10-bit broadcast week leaves the cycle to the year of the
    # observation, which every decoder is given.
    @test_throws UndefKeywordError rinex_ephemeris(decoder)
    @test eph.week == GPS_WEEK
    @test rinex_ephemeris(decoder; approximate_year = 2001).week == GPS_WEEK - 1024
    @test eph.toc == GPS_TOC
    # Clock polynomial and group delay pass through unscaled.
    @test eph.af0 == -2.989266067743e-5
    @test eph.af1 == 1.364242052659e-12
    @test eph.af2 == 0.0
    @test eph.tgd == -1.071020960808e-8
    # RINEX wants angles in radians, which is what the decoder already holds:
    # it applies the ICD's semicircle scaling as it parses the message, so
    # scaling again here would double it. A GPS orbit is inclined ~55°, which
    # a semicircle/radian slip would put near 170°.
    @test eph.m0 == 2.79930
    @test eph.omega0 == 2.91237
    @test eph.i0 == 0.947436
    @test eph.omega == 0.577340
    @test eph.deltan == 5.19633e-9
    @test eph.omegadot == -8.29275e-9
    @test eph.idot == -2.23225e-10
    @test rad2deg(eph.i0) ≈ 54.3 atol = 1.0
    # And the orbit it describes is a GPS one: a ~26 560 km semi-major axis,
    # nearly circular.
    @test eph.sqrt_a^2 ≈ 2.656e7 rtol = 1e-3
    @test eph.e < 0.02
    @test eph.crs == -4.49375e1
    @test eph.cuc == -2.296641469002e-6
    @test eph.toe == GPS_TOW
    @test eph.iode == 63
    @test eph.iodc == 63
    @test eph.sv_health == 0
    # URA index 0 is 2 m.
    @test eph.sv_accuracy == 2.0
    @test eph.codes_on_l2 == 1
    @test eph.l2p_data_flag == 0
    @test eph.transmission_time == 82596
    # The broadcast flag only says "nominal" or "extended"; nominal is four
    # hours.
    @test eph.fit_interval == 4.0
    extended = decoder_with(GPSL1CA(), 13, gps_lnav_data(; fit_interval = true))
    @test rinex_ephemeris(extended; approximate_year = YEAR).fit_interval == 6.0
    # An unhealthy satellite's 6-bit health word is written as the number it
    # encodes.
    unhealthy = decoder_with(GPSL1CA(), 13, gps_lnav_data(; sv_health = 0b111111))
    @test rinex_ephemeris(unhealthy; approximate_year = YEAR).sv_health == 63
    # User range accuracy across both segments of IS-GPS-200 Table 20-I, the
    # nominal values of the odd indices below 6 rounded as RINEX 3.05 Table A6
    # asks, and the index without a prediction, which the table writes as
    # 8192 m, "use at own risk".
    accuracy(index) = rinex_ephemeris(
        decoder_with(GPSL1CA(), 13, gps_lnav_data(; URA_index = index));
        approximate_year = YEAR,
    ).sv_accuracy
    @test accuracy(1) == 2.8
    @test accuracy(5) == 11.3
    @test accuracy(6) == 16.0
    @test accuracy(7) == 32.0
    @test accuracy(14) == 4096.0
    @test accuracy(15) == 8192.0

    # The record is written as it comes.
    lines = written_lines(RinexNavWriter, RinexNavHeader()) do writer
        @test write_ephemeris!(writer, eph)
    end
    @test startswith(body_lines(lines)[1], "G13 2020 09 24 00 00 00")
end

@testset "a message that is not complete has no record" begin
    # A partially decoded message would write zeros into the record.
    partial = decoder_with(GPSL1CA(), 13, gps_lnav_data(; sqrt_A = nothing))
    @test isnothing(get_broadcast_ephemeris(partial))
    @test isnothing(rinex_ephemeris(partial; approximate_year = YEAR))
    @test isnothing(
        rinex_ephemeris(GNSSDecoderState(GalileoE1B(), 24); approximate_year = YEAR),
    )
    # And without a decoded week a record cannot be dated.
    weekless = decoder_with(GalileoE1B(), 24, galileo_inav_data(; WN = nothing))
    @test isnothing(rinex_ephemeris(weekless; approximate_year = YEAR))
    # It will have one once it is complete.
    @test has_rinex_ephemeris(partial)
    @test has_rinex_ephemeris(GNSSDecoderState(GalileoE1B(), 24))
end

@testset "an ephemeris broadcast across a week crossover" begin
    # Late on a Saturday the next week's ephemeris is already on the air, its
    # reference times at zero of that week. The record carries the week of
    # `toe`, and the transmission time on that week's count.
    ahead = rinex_ephemeris(
        decoder_with(GPSL1CA(), 13, gps_lnav_data(; TOW = 604000, t_oe = 0, t_oc = 0));
        approximate_year = YEAR,
    )
    @test ahead.week == GPS_WEEK + 1
    @test ahead.toc == GPS_TOC + Day(3)
    @test ahead.transmission_time == 604000 - 604800
    # Just after the crossover, the last ephemeris of the old week may still be
    # broadcast.
    behind = rinex_ephemeris(
        decoder_with(
            GalileoE1B(),
            24,
            galileo_inav_data(; TOW = 30, t_0e = 597600.0, t_0c = 597600.0),
        );
        approximate_year = YEAR,
    )
    @test behind.week == GPS_WEEK - 1
    @test behind.toc == GPS_TOC - Day(11) + Second(597600)
    @test behind.transmission_time == 30 + 604800
end

@testset "a week number decoded before the week crossover" begin
    # The time of week updates with every message and the week number only with some, so
    # just after a crossover a decoder still holds the old week number. The record is
    # dated in the new week, not a week early.
    kept_week = (; TOW = 30, time_of_week_at_last_WN = 604770)
    gps = rinex_ephemeris(
        decoder_with(GPSL1CA(), 13, gps_lnav_data(; kept_week..., t_oe = 0, t_oc = 0));
        approximate_year = YEAR,
    )
    @test gps.week == GPS_WEEK + 1
    @test gps.toc == GPS_TOC + Day(3)
    @test gps.transmission_time == 30
    galileo = rinex_ephemeris(
        decoder_with(
            GalileoE1B(),
            24,
            galileo_inav_data(; kept_week..., t_0e = 0.0, t_0c = 0.0),
        );
        approximate_year = YEAR,
    )
    @test galileo.week == GPS_WEEK + 1
    @test galileo.toc == GPS_TOC + Day(3)
    @test galileo.transmission_time == 30
    beidou = rinex_ephemeris(
        decoder_with(
            BeiDouB1I(),
            24,
            beidou_dnav_data(;
                SOW = 30,
                time_of_week_at_last_WN = 604770,
                t_oe = 0,
                t_oc = 0,
            ),
        );
        approximate_year = YEAR,
    )
    @test beidou.week == BDT_WEEK + 1
    @test beidou.toc == DateTime(2020, 1, 5)
    @test beidou.transmission_time == 30
end

@testset "Galileo ephemeris records" begin
    decoder = decoder_with(GalileoE1B(), 24, galileo_inav_data())
    eph = rinex_ephemeris(decoder; approximate_year = YEAR)
    @test eph isa GalileoEphemeris
    @test eph.prn == 24
    d = decoder.data
    @test broadcast_orbit_and_clock(
        eph,
        d,
        (d.t_0e, d.t_0c, d.a_f0, d.a_f1, d.a_f2, d.i_dot),
    )
    # Galileo's 12-bit week counts from GPS week 1024, so the record's week is
    # GPS-aligned. The week is broadcast whole, so the year is not read.
    @test eph.week == GPS_WEEK
    @test rinex_ephemeris(decoder; approximate_year = 2001) == eph
    @test eph.toc == GPS_TOC
    @test eph.iodnav == 37
    @test eph.bgd_e5a_e1 == 2.7939677238e-9
    @test eph.bgd_e5b_e1 == 3.4924596548e-9
    # I/NAV from E1-B with E5b/E1 clock terms: bit 0 and bit 9.
    @test eph.data_sources == 1 + 512
    # The same message decoded from E5b says so: bit 2 instead of bit 0.
    e5b = decoder_with(GalileoE5bI(), 24, galileo_inav_data())
    @test rinex_ephemeris(e5b; approximate_year = YEAR).data_sources == 4 + 512
    # SISA index 107 falls in the fourth segment of Table 92: 2 m + 0.16 m per
    # step.
    @test eph.sisa ≈ 2.0 + 0.16 * 7
    @test eph.sv_health == 0
    @test eph.m0 == -1.42357
    # A Galileo orbit: inclined ~56°, semi-major axis ~29 600 km.
    @test rad2deg(eph.i0) ≈ 55.9 atol = 1.0
    @test eph.sqrt_a^2 ≈ 2.960e7 rtol = 1e-3
    @test eph.transmission_time == 82596

    # A degraded E1-B: the data-validity bit is bit 0 and the two health bits
    # sit above it, while E5b - healthy in the same message - leaves bits 6-8
    # clear.
    degraded = decoder_with(
        GalileoE1B(),
        24,
        galileo_inav_data(;
            E1B_SHS = GNSSDecoder.signal_out_of_service,
            E1B_DVS = GNSSDecoder.working_without_guarantee,
        ),
    )
    @test rinex_ephemeris(degraded; approximate_year = YEAR).sv_health == 0b011
    e5b_down = decoder_with(
        GalileoE1B(),
        24,
        galileo_inav_data(; E5b_SHS = GNSSDecoder.signal_out_of_service),
    )
    @test rinex_ephemeris(e5b_down; approximate_year = YEAR).sv_health == 0b010_000_000

    # Signal-in-space accuracy across every segment of the table, plus the
    # two ranges that mean no prediction is available.
    sisa(index) = rinex_ephemeris(
        decoder_with(GalileoE1B(), 24, galileo_inav_data(; SISA_E1_E5b = index));
        approximate_year = YEAR,
    ).sisa
    @test sisa(0) == 0.0
    @test sisa(49) ≈ 0.49
    @test sisa(50) ≈ 0.5
    @test sisa(74) ≈ 0.98
    @test sisa(75) ≈ 1.0
    @test sisa(99) ≈ 1.96
    @test sisa(100) ≈ 2.0
    @test sisa(125) ≈ 6.0
    @test sisa(200) == -1.0
    @test sisa(255) == -1.0
end

@testset "BeiDou D1 ephemeris record" begin
    decoder = decoder_with(BeiDouB1I(), 21, beidou_dnav_data())
    eph = rinex_ephemeris(decoder; approximate_year = YEAR)
    d = decoder.data
    @test broadcast_orbit_and_clock(eph, d, (d.t_oe, d.t_oc, d.a_0, d.a_1, d.a_2, d.IDOT))
    @test eph isa BeiDouEphemeris
    @test eph.prn == 21
    # BDS counts its own weeks from its own origin, so the record's week is
    # the broadcast one as it stands, and the epoch it makes is BDT. Reading
    # it as a GPS week would date the record in 2033 instead.
    @test eph.week == BDT_WEEK
    @test eph.toc == DateTime(2020, 1, 2)
    @test eph.toe == Float64(BDT_SOW)
    @test eph.sqrt_a ≈ 5.282622100830e3
    @test eph.i0 ≈ 9.626440735042e-1
    # The two group delays and the age counters land in their own fields.
    @test eph.tgd1_b1_b3 ≈ -1.1e-8
    @test eph.tgd2_b2_b3 ≈ -1.17e-8
    @test (eph.aode, eph.aodc) == (1, 1)
    @test eph.sath1 == 0
    # URAI 0 is 2.0 m by the same two segments as GPS, and the top of the
    # range, no prediction, is 8192 m, "use at own risk", as for GPS (RINEX
    # 3.05 Table A14), not the -1 of Galileo's NAPA.
    @test eph.sv_accuracy == 2.0
    accuracy(index) = rinex_ephemeris(
        decoder_with(BeiDouB1I(), 21, beidou_dnav_data(; URAI = index));
        approximate_year = YEAR,
    ).sv_accuracy
    @test accuracy(14) == 4096.0
    @test accuracy(15) == 8192.0

    # The transmission time refers to the record's own week: a subframe
    # received just after a week crossover is counted from the week before,
    # which its `toe` belongs to.
    @test eph.transmission_time == Float64(BDT_SOW + 65)
    rolled = rinex_ephemeris(
        decoder_with(BeiDouB1I(), 21, beidou_dnav_data(; SOW = 30, t_oe = 604000));
        approximate_year = YEAR,
    )
    @test rolled.transmission_time == 30 + 604800
    @test rolled.week == BDT_WEEK - 1

    lines = written_lines(RinexNavWriter, RinexNavHeader()) do writer
        @test write_ephemeris!(writer, eph)
    end
    @test startswith(body_lines(lines)[1], "C21 2020 01 02 00 00 00")
end

@testset "RINEX 3.05 has no record for the CNAV messages" begin
    # GPS L5 and L2C and BDS B1C broadcast a quasi-Keplerian ephemeris RINEX
    # 3.05 cannot express, so those decoders yield no record.
    for signal in (GPSL5I(), GPSL2CM())
        @test isnothing(
            rinex_ephemeris(
                GNSSDecoderState(signal, 3);
                approximate_year = YEAR,
                version = 3.05,
            ),
        )
        @test !has_rinex_ephemeris(GNSSDecoderState(signal, 3); version = 3.05)
        # RINEX 4.02 has one, which this one has not decoded yet.
        @test isnothing(
            rinex_ephemeris(GNSSDecoderState(signal, 3); approximate_year = YEAR),
        )
        @test has_rinex_ephemeris(GNSSDecoderState(signal, 3))
    end
    b1c = decoder_with(BeiDouB1C_D(), 21, GNSSDecoder.BeiDouCNAV1Data())
    @test isnothing(rinex_ephemeris(b1c; approximate_year = YEAR, version = 3.05))
    @test !has_rinex_ephemeris(b1c; version = 3.05)
    @test has_rinex_ephemeris(GNSSDecoderState(GalileoE5aI(), 24))
    @test has_rinex_ephemeris(GNSSDecoderState(BeiDouB1I(), 21))
end

# GPS subframe 4 page 18: the Klobuchar ionosphere model, the UTC offset and
# the leap seconds.
gps_page_18(; kwargs...) = gps_lnav_data(;
    α_0 = 1.0244548321e-8,
    α_1 = 2.2351741791e-8,
    α_2 = -5.9604644775e-8,
    α_3 = -1.1920928955e-7,
    β_0 = 8.8064e4,
    β_1 = 4.9152e4,
    β_2 = -6.5536e4,
    β_3 = -1.9661e5,
    A_0 = -9.3132257462e-10,
    A_1 = -7.1054273576e-15,
    t_ot = 5.8982e5,
    WN_t = 76,
    Δt_LS = 18,
    Δt_LSF = 18,
    WN_LSF = 137,
    DN = 7,
    kwargs...,
)

@testset "navigation-header records of GPS" begin
    gps = decoder_with(GPSL1CA(), 13, gps_page_18())
    header =
        add_header_records!(RinexNavHeader(), gps; approximate_year = YEAR, version = 3.05)
    iono = header.ionospheric_corrections
    @test [c.type for c in iono] == ["GPSA", "GPSB"]
    @test iono[1].parameters ==
          (1.0244548321e-8, 2.2351741791e-8, -5.9604644775e-8, -1.1920928955e-7)
    utc = only(header.time_system_corrections)
    @test utc.type == "GPUT"
    # It names the satellite it was broadcast by.
    @test utc.satellite_id == "G13"
    @test utc.a0 == -9.3132257462e-10
    # The reference week is broadcast in 8 bits (76 is week 2124 mod 256),
    # but RINEX wants the continuous one.
    @test utc.reference_week == GPS_WEEK
    # The four-field leap-second record, which some parsers require. Its week,
    # 137 in 8 bits, is the one nearest the current week: 2185. GPS counts
    # against the epoch a blank identifier is read as.
    leap = header.leap_seconds
    @test (leap.count, leap.future_count, leap.week, leap.day) == (18, 18, 2185, 7)
    @test leap.time_system == ""

    # Collected again from the same message, or a newer one, a record is
    # replaced rather than repeated.
    add_header_records!(header, gps; approximate_year = YEAR, version = 3.05)
    newer = decoder_with(GPSL1CA(), 5, gps_page_18(; α_0 = 2.0e-8))
    add_header_records!(header, newer; approximate_year = YEAR, version = 3.05)
    @test [c.type for c in header.ionospheric_corrections] == ["GPSA", "GPSB"]
    @test header.ionospheric_corrections[1].parameters[1] == 2.0e-8
    @test length(header.time_system_corrections) == 1

    # A satellite that has not sent page 18 yet contributes nothing.
    empty = add_header_records!(
        RinexNavHeader(),
        decoder_with(GPSL1CA(), 13, gps_lnav_data());
        approximate_year = YEAR,
        version = 3.05,
    )
    @test isempty(empty.ionospheric_corrections)
    @test isempty(empty.time_system_corrections)
    @test isnothing(empty.leap_seconds)
    # Without the decoder's week the truncated weeks cannot be resolved: the
    # UTC and leap-second records wait for it.
    weekless = add_header_records!(
        RinexNavHeader(),
        decoder_with(GPSL1CA(), 13, gps_page_18(; WN = nothing));
        approximate_year = YEAR,
        version = 3.05,
    )
    @test length(weekless.ionospheric_corrections) == 2
    @test isempty(weekless.time_system_corrections)
    @test isnothing(weekless.leap_seconds)
    @test_throws UndefKeywordError add_header_records!(RinexNavHeader(), gps)
    # A message without header records leaves the header as it was.
    @test add_header_records!(
        header,
        GNSSDecoderState(GPSL5I(), 3);
        approximate_year = YEAR,
        version = 3.05,
    ) === header

    # The header is written as it was collected.
    lines = written_lines(RinexNavWriter, header) do writer
        write_ephemeris!(writer, rinex_ephemeris(gps; approximate_year = YEAR))
    end
    @test count(l -> label(l) == "IONOSPHERIC CORR", lines) == 2
    @test only(filter(l -> label(l) == "LEAP SECONDS", lines))[1:24] ==
          "    18    18  2185     7"
end

@testset "navigation-header records of Galileo" begin
    # The NeQuick coefficients, and word types 6 and 10: the UTC offset and
    # the Galileo-to-GPS time offset.
    galileo = decoder_with(
        GalileoE1B(),
        24,
        galileo_inav_data(;
            a_i0 = 4.5e1,
            a_i1 = 1.5625e-2,
            a_i2 = -3.0517578125e-3,
            A_0 = -9.3132257462e-10,
            A_1 = -7.1054273576e-15,
            t_0t = 5.184e5,
            WN_0t = 76,
            A_0G = 1.8626451492e-9,
            A_1G = 8.8817841970e-16,
            t_0G = 5.184e5,
            WN_0G = 12,
        ),
    )
    header = add_header_records!(
        RinexNavHeader(),
        galileo;
        approximate_year = YEAR,
        version = 3.05,
    )
    iono = only(header.ionospheric_corrections)
    @test iono.type == "GAL"
    @test iono.parameters == (4.5e1, 1.5625e-2, -3.0517578125e-3)
    corrections = header.time_system_corrections
    @test [c.type for c in corrections] == ["GAUT", "GAGP"]
    # The UTC week is broadcast in 8 bits and the GGTO week in 6 (12 is week
    # 2124 mod 64); both are written as the continuous week aligned with GPS.
    @test [c.reference_week for c in corrections] == [GPS_WEEK, GPS_WEEK]
    @test add_header_records!(
        RinexNavHeader(),
        galileo;
        approximate_year = 2001,
        version = 3.05,
    ).time_system_corrections == corrections
end

@testset "navigation-header records of BeiDou" begin
    broadcast = (;
        α_0 = 1.0244548321e-8,
        α_1 = 2.2351741791e-8,
        α_2 = -5.9604644775e-8,
        α_3 = -1.1920928955e-7,
        β_0 = 8.8064e4,
        β_1 = 4.9152e4,
        β_2 = -6.5536e4,
        β_3 = -1.9661e5,
        A_0UTC = -9.3132257462e-10,
        A_1UTC = -7.1054273576e-15,
        Δt_LS = 4,
        Δt_LSF = 4,
        WN_LSF = mod(BDT_WEEK + 3, 256),
        DN = 2,
    )
    data = beidou_dnav_data(; broadcast...)
    header = add_header_records!(
        RinexNavHeader(),
        decoder_with(BeiDouB1I(), 21, data);
        approximate_year = YEAR,
        version = 3.05,
    )
    iono = header.ionospheric_corrections
    @test [c.type for c in iono] == ["BDSA", "BDSB"]
    # The BDS ionosphere records carry the transmission the coefficients
    # arrived on, which RINEX makes mandatory for BDS alone: the satellite,
    # and the hour of the day as a letter. Second 345665 of a BDT week is
    # 00h-01h of its fifth day, so `A`.
    @test all(c -> c.prn == 21 && c.time_mark == 'A', iono)
    # Several sets a day are told apart by when and by whom they were sent,
    # so another satellite's set is a record of its own.
    add_header_records!(
        header,
        decoder_with(BeiDouB1I(), 22, data);
        approximate_year = YEAR,
        version = 3.05,
    )
    @test length(header.ionospheric_corrections) == 4
    utc = only(header.time_system_corrections)
    @test utc.type == "BDUT"
    @test utc.reference_week == BDT_WEEK
    # BDS's broadcast leap seconds are BDT - UTC, 14 fewer than the GPS - UTC
    # a blank identifier is read as, and its week and day count from the BDT
    # epoch. Naming the time system is what makes those numbers mean what
    # they say.
    leap = header.leap_seconds
    @test (leap.count, leap.future_count, leap.day) == (4, 4, 2)
    @test leap.time_system == "BDT"
    # The event's week is broadcast in 8 bits, and written as the continuous
    # BDT week.
    @test leap.week == BDT_WEEK + 3
    # Without a second of week there is no mark to give, so no record is
    # claimed.
    unmarked = beidou_dnav_data(; broadcast..., SOW = nothing)
    @test isempty(
        add_header_records!(
            RinexNavHeader(),
            decoder_with(BeiDouB1I(), 21, unmarked);
            approximate_year = YEAR,
            version = 3.05,
        ).ionospheric_corrections,
    )
end

@testset "the leap seconds of a mixed file count GPS time" begin
    gps = decoder_with(GPSL1CA(), 13, gps_page_18())
    bds = decoder_with(
        BeiDouB1I(),
        21,
        beidou_dnav_data(; Δt_LS = 4, Δt_LSF = 4, WN_LSF = mod(BDT_WEEK + 3, 256), DN = 2),
    )
    for decoders in ((gps, bds), (bds, gps))
        header = RinexNavHeader()
        foreach(
            d -> add_header_records!(header, d; approximate_year = YEAR, version = 3.05),
            decoders,
        )
        @test header.leap_seconds.count == 18
    end
    # And a decoded record, which announces the next event, over a count given
    # by hand, which does not.
    header = RinexNavHeader(; leap_seconds = LeapSeconds(18))
    add_header_records!(header, gps; approximate_year = YEAR, version = 3.05)
    @test header.leap_seconds.week == 2185
end

@testset "header records of messages without an ephemeris record" begin
    # GPS CNAV (L5, L2C) and the BDS B-CNAV messages have no RINEX 3.05
    # ephemeris record, but broadcast the same header records as LNAV and
    # D1/D2: the reference weeks in 13 bits, and a UTC drift rate the header
    # record has no field for.
    leap = (; Δt_LS = 18, Δt_LSF = 18, DN = 7)
    l5 = decoder_with(
        GPSL5I(),
        3,
        GNSSDecoder.GPSCNAVData(;
            WN = GPS_WEEK,
            TOW = GPS_TOW,
            α_0 = 1.0244548321e-8,
            α_1 = 2.2351741791e-8,
            α_2 = -5.9604644775e-8,
            α_3 = -1.1920928955e-7,
            β_0 = 8.8064e4,
            β_1 = 4.9152e4,
            β_2 = -6.5536e4,
            β_3 = -1.9661e5,
            A_0 = -9.3132257462e-10,
            A_1 = -7.1054273576e-15,
            A_2 = 0.0,
            t_ot = 518400,
            WN_ot = GPS_WEEK,
            WN_LSF = 2185,
            leap...,
            # GPS time less Galileo time, ID 1 naming Galileo (IS-GPS-705).
            GGTO_ID = 1,
            A_0GGTO = 1.0e-9,
            A_1GGTO = 2.0e-15,
            A_2GGTO = 0.0,
            t_GGTO = 345600,
            WN_GGTO = GPS_WEEK,
        ),
    )
    @test !has_rinex_ephemeris(l5; version = 3.05)
    header =
        add_header_records!(RinexNavHeader(), l5; approximate_year = YEAR, version = 3.05)
    @test [c.type for c in header.ionospheric_corrections] == ["GPSA", "GPSB"]
    utc, ggto = header.time_system_corrections
    @test (utc.type, utc.a0, utc.reference_time, utc.reference_week) ==
          ("GPUT", -9.3132257462e-10, 518400, GPS_WEEK)
    # GAGP is Galileo less GPS time, so GPS's GGTO is written negated (RINEX
    # 3.05 Table A5: a0 = -A0GGTO, a1 = -A1GGTO).
    @test (ggto.type, ggto.a0, ggto.a1, ggto.reference_time, ggto.reference_week) ==
          ("GAGP", -1.0e-9, -2.0e-15, 345600, GPS_WEEK)
    leap = header.leap_seconds
    @test (leap.count, leap.week, leap.day, leap.time_system) == (18, 2185, 7, "")

    # B1C: BDT's UTC offset with the reference epoch D1/D2 does not broadcast,
    # and BDT leap seconds. Its ionosphere is BDGIM, which RINEX 3.05 has no
    # record for.
    b1c = decoder_with(
        BeiDouB1C_D(),
        21,
        GNSSDecoder.BeiDouCNAV1Data(;
            WN = BDT_WEEK,
            A_0UTC = -9.3132257462e-10,
            A_1UTC = -7.1054273576e-15,
            A_2UTC = 0.0,
            t_ot = 518400,
            WN_ot = BDT_WEEK,
            Δt_LS = 4,
            Δt_LSF = 4,
            WN_LSF = BDT_WEEK + 3,
            DN = 2,
        ),
    )
    @test !has_rinex_ephemeris(b1c; version = 3.05)
    header =
        add_header_records!(RinexNavHeader(), b1c; approximate_year = YEAR, version = 3.05)
    @test isempty(header.ionospheric_corrections)
    utc = only(header.time_system_corrections)
    @test (utc.type, utc.reference_time, utc.reference_week) == ("BDUT", 518400, BDT_WEEK)
    leap = header.leap_seconds
    @test (leap.count, leap.week, leap.day, leap.time_system) == (4, BDT_WEEK + 3, 2, "BDT")
end

@testset "the newest time system correction is written, and Galileo's GGTO" begin
    # Two GPS satellites around an upload, one still broadcasting the older UTC
    # set: the newer reference epoch is written, whichever decoder comes last.
    older = decoder_with(GPSL1CA(), 13, gps_page_18())
    newer = decoder_with(GPSL1CA(), 5, gps_page_18(; t_ot = 61440, WN_t = 77))
    for decoders in ((older, newer), (newer, older))
        header = RinexNavHeader()
        foreach(
            d -> add_header_records!(header, d; approximate_year = YEAR, version = 3.05),
            decoders,
        )
        utc = only(header.time_system_corrections)
        @test (utc.reference_week, utc.reference_time, utc.satellite_id) ==
              (GPS_WEEK + 1, 61440, "G05")
    end

    # Galileo's own offset to GPS time and the one GPS CNAV broadcasts toward
    # Galileo are both GAGP: Galileo's is written, even where GPS's is newer.
    galileo = decoder_with(
        GalileoE1B(),
        24,
        galileo_inav_data(;
            A_0G = 1.8626451492e-9,
            A_1G = 8.8817841970e-16,
            t_0G = 5.184e5,
            WN_0G = 12,
        ),
    )
    gps = decoder_with(
        GPSL5I(),
        3,
        GNSSDecoder.GPSCNAVData(;
            WN = GPS_WEEK,
            TOW = GPS_TOW,
            GGTO_ID = 1,
            A_0GGTO = 1.0e-9,
            A_1GGTO = 2.0e-15,
            A_2GGTO = 0.0,
            t_GGTO = 345600,
            WN_GGTO = GPS_WEEK + 1,
        ),
    )
    for decoders in ((galileo, gps), (gps, galileo))
        header = RinexNavHeader()
        foreach(
            d -> add_header_records!(header, d; approximate_year = YEAR, version = 3.05),
            decoders,
        )
        gagp = only(filter(c -> c.type == "GAGP", header.time_system_corrections))
        @test (gagp.a0, gagp.reference_week, gagp.satellite_id) ==
              (1.8626451492e-9, GPS_WEEK, "E24")
    end
end

# The quasi-Keplerian orbit and the clock the CNAV messages share, under the names of
# the GPS ones; the BDS names of the clock are given by each message.
const CNAV_ORBIT = (;
    A_dot = 2.0e-3,
    Δn_0 = 4.6e-9,
    Δn_0_dot = -1.3e-14,
    M_0 = 1.88,
    e = 3.3e-4,
    ω = -1.73,
    Ω_0 = 0.517,
    i_0 = 0.96,
    C_is = 2.3e-8,
    C_ic = -4.6e-9,
    C_rs = 0.69,
    C_rc = 217.0,
    C_us = 8.3e-6,
    C_uc = 1.0e-8,
)
gps_cnav_data(::Type{T}; kwargs...) where {T} = T(;
    CNAV_ORBIT...,
    WN = GPS_WEEK,
    ΔA = 100.0,
    ΔΩ_dot = 1.0e-11,
    IDOT = -2.9e-10,
    t_oe = GPS_TOW,
    t_oc = GPS_TOW,
    t_op = GPS_TOW - 7200,
    # Week 2124 in the eight bits it is broadcast in.
    WN_op = mod(GPS_WEEK, 256),
    a_f0 = 1.3e-4,
    a_f1 = 7.2e-12,
    a_f2 = 0.0,
    URA_ED_index = 0,
    URA_NED0_index = -2,
    URA_NED1_index = 2,
    URA_NED2_index = 5,
    T_GD = -8.7e-9,
    ISC_L1CA = -5.8e-10,
    ISC_L2C = -6.6e-9,
    ISC_L5I5 = -1.1e-8,
    ISC_L5Q5 = -1.2e-8,
    integrity_status_flag = true,
    kwargs...,
)
cnav_data(; kwargs...) = gps_cnav_data(
    GNSSDecoder.GPSCNAVData;
    TOW = GPS_TOW - 3600,
    alert_flag = true,
    l2c_phasing = false,
    l1_health = true,
    l2_health = false,
    l5_health = false,
    kwargs...,
)

@testset "GPS CNAV and CNAV-2 ephemeris records" begin
    decoder = decoder_with(GPSL5I(), 3, cnav_data())
    eph = rinex_ephemeris(decoder; approximate_year = YEAR)
    @test eph isa GPSCNAVEphemeris
    @test (eph.prn, eph.toc) == (3, GPS_TOC)
    # RINEX takes the semi-major axis and the rate of right ascension whole, off the
    # reference values of IS-GPS-200 Table 30-I.
    @test eph.sqrt_a0 ≈ sqrt(26_559_710 + 100)
    @test eph.omegadot ≈ -2.6e-9 * 3.1415926535898 + 1.0e-11
    @test (eph.adot, eph.deltan0, eph.deltan0_dot) == (2.0e-3, 4.6e-9, -1.3e-14)
    @test (eph.idot, eph.crs, eph.crc, eph.cuc, eph.cic) ==
          (-2.9e-10, 0.69, 217, 1e-8, -4.6e-9)
    @test (eph.urai_ed, eph.urai_ned0, eph.urai_ned1, eph.urai_ned2) == (0, -2, 2, 5)
    @test (eph.isc_l1ca, eph.isc_l2c, eph.isc_l5i5, eph.isc_l5q5) ==
          (-5.8e-10, -6.6e-9, -1.1e-8, -1.2e-8)
    @test (eph.top, eph.week_op) == (GPS_TOW - 7200, GPS_WEEK)
    # L1 the highest of the health bits; the integrity status in bit 0 of the flags and
    # the alert in bit 2.
    @test (eph.sv_health, eph.flags) == (0b100, 0b101)
    @test eph.transmission_time == GPS_TOW - 3600
    # L2C broadcasts the same message, so its record is the same and written once.
    l2c = rinex_ephemeris(decoder_with(GPSL2CM(), 3, cnav_data()); approximate_year = YEAR)
    body = body_lines(written_lines(RinexNavWriter; version = 4.02) do writer
        @test write_ephemeris!(writer, eph)
        @test !write_ephemeris!(writer, l2c)
    end)
    @test body[1] == "> EPH G03 CNAV"

    # The record waits for the group delays, which message type 30 alone carries, and
    # for clock and ephemeris to be of one epoch, as it has one field for both.
    incomplete(; kwargs...) = isnothing(
        rinex_ephemeris(
            decoder_with(GPSL5I(), 3, cnav_data(; kwargs...));
            approximate_year = YEAR,
        ),
    )
    @test incomplete(; T_GD = nothing)
    @test incomplete(; l5_health = nothing)
    @test incomplete(; t_oc = GPS_TOW - 7200)

    # Over a week crossover the transmission counts from the week of the epoch, and the
    # prediction week is the one next to the broadcast.
    crossover = rinex_ephemeris(
        decoder_with(
            GPSL5I(),
            3,
            cnav_data(; TOW = 604000, t_oe = 0, t_oc = 0, WN_op = mod(GPS_WEEK - 1, 256)),
        );
        approximate_year = YEAR,
    )
    @test crossover.toc == GPS_TOC + Day(3)
    @test crossover.transmission_time == 604000 - 604800
    @test crossover.week_op == GPS_WEEK - 1

    cnav2 = rinex_ephemeris(
        decoder_with(
            GPSL1C_D(),
            3,
            gps_cnav_data(
                GNSSDecoder.GPSCNAV2Data;
                TOI = 10,
                ITOW = 47,
                l1c_health = true,
                ISC_L1CD = -3.4e-10,
                ISC_L1CP = -7.8e-10,
            ),
        );
        approximate_year = YEAR,
    )
    @test cnav2 isa GPSCNAV2Ephemeris
    @test (cnav2.isc_l1cd, cnav2.isc_l1cp) == (-3.4e-10, -7.8e-10)
    @test (cnav2.sv_health, cnav2.flags) == (1, 1)
    @test cnav2.transmission_time == 47 * 7200 + 10 * 18
end

const BEIDOU_CNAV = (;
    CNAV_ORBIT...,
    WN = BDT_WEEK,
    SatType = 3,
    ΔA = 100.0,
    Ω_dot = -6.6e-9,
    i_0_dot = 4.7e-10,
    t_oe = BDT_SOW,
    t_oc = BDT_SOW,
    t_op = BDT_SOW - 3600,
    a_0 = -8.5e-4,
    a_1 = 1.1e-11,
    a_2 = 0.0,
    SISAI_oe = 1,
    SISAI_ocb = 2,
    SISAI_oc1 = 3,
    SISAI_oc2 = 4,
    SISMAI = 15,
    HS = 1,
)

@testset "BeiDou B-CNAV ephemeris records" begin
    record(signal, data) =
        rinex_ephemeris(decoder_with(signal, 21, data); approximate_year = YEAR)
    common(eph) = (
        eph.toc,
        eph.toe,
        eph.top,
        eph.sat_type,
        (eph.sisai_oe, eph.sisai_ocb, eph.sisai_oc1, eph.sisai_oc2),
        (eph.sismai, eph.sv_health),
        eph.sqrt_a0 ≈ sqrt(27_906_100 + 100),
        (eph.omegadot, eph.idot),
    )
    expected = (
        DateTime(2020, 1, 2),
        BDT_SOW,
        BDT_SOW - 3600,
        3,
        (1, 2, 3, 4),
        (15, 1),
        true,
        (-6.6e-9, 4.7e-10),
    )
    b1c_data(; kwargs...) = GNSSDecoder.BeiDouCNAV1Data(;
        BEIDOU_CNAV...,
        HOW = 95,
        SOH = 100,
        IODC = 274,
        IODE = 18,
        T_GDB2ap = -2.9e-9,
        ISC_B1Cd = -3.4e-10,
        T_GDB1Cp = 2.3e-8,
        DIF = true,
        SIF = false,
        AIF = true,
        kwargs...,
    )
    b1c = record(BeiDouB1C_D(), b1c_data())
    @test b1c isa BeiDouCNAV1Ephemeris
    @test common(b1c) == expected
    @test (b1c.isc_b1cd, b1c.tgd_b1cp, b1c.tgd_b2ap) == (-3.4e-10, 2.3e-8, -2.9e-9)
    # DIF, SIF and AIF from the highest bit down.
    @test (b1c.integrity_flags, b1c.iodc, b1c.iode) == (0b101, 274, 18)
    @test b1c.transmission_time ==
          get_broadcast_time_of_week(decoder_with(BeiDouB1C_D(), 21, b1c_data()))
    # The accuracy indices come apart from the ephemeris.
    @test isnothing(record(BeiDouB1C_D(), b1c_data(; SISAI_oc1 = nothing)))
    @test isnothing(record(BeiDouB1C_D(), b1c_data(; AIF = nothing)))

    b2a = record(
        BeiDouB2aI(),
        GNSSDecoder.BeiDouCNAV2Data(;
            BEIDOU_CNAV...,
            SOW = BDT_SOW + 3,
            SOW_mt10 = BDT_SOW - 3,
            SOW_mt11 = BDT_SOW,
            IODC = 19,
            IODE = 19,
            T_GDB2ap = -2.9e-9,
            ISC_B2ad = -2.5e-9,
            T_GDB1Cp = 2.3e-8,
            DIF_B2a = true,
            SIF_B2a = false,
            AIF_B2a = false,
            DIF_B1C = false,
            SIF_B1C = true,
            AIF_B1C = true,
        ),
    )
    @test b2a isa BeiDouCNAV2Ephemeris
    @test common(b2a) == expected
    @test (b2a.isc_b2ad, b2a.integrity_flags) == (-2.5e-9, 0b100_011)
    @test b2a.transmission_time == BDT_SOW + 3

    b2b = record(
        BeiDouB2bI(),
        GNSSDecoder.BeiDouCNAV3Data(;
            BEIDOU_CNAV...,
            SOW = BDT_SOW + 1,
            T_GDB2bI = -1.7e-9,
            DIF_I = false,
            SIF_I = true,
            AIF_I = false,
        ),
    )
    @test b2b isa BeiDouCNAV3Ephemeris
    @test common(b2b) == expected
    @test (b2b.tgd_b2bi, b2b.integrity_flags) == (-1.7e-9, 0b010)
end

@testset "the system messages of a decoder" begin
    messages(signal, prn, data) =
        system_messages(decoder_with(signal, prn, data); approximate_year = YEAR)
    offsets(list) = Dict(m.type => m for m in list if m isa SystemTimeOffset)

    lnav = messages(GPSL1CA(), 13, gps_page_18())
    utc, ionosphere = lnav
    @test length(lnav) == 2
    @test (utc.type, utc.prn, utc.message_type, utc.utc_id) ==
          ("GPUT", 13, "LNAV", "UTC(USNO)")
    # Second 589820 of the GPS week that starts on 2020-09-20.
    @test utc.reference_epoch == DateTime(2020, 9, 20) + Second(589820)
    @test utc.transmission_time == 82596
    @test ionosphere isa KlobucharIonosphere
    @test ionosphere.alpha[1] == 1.0244548321e-8 && ionosphere.beta[4] == -1.9661e5
    @test ionosphere.transmission_epoch == DateTime(2020, 9, 20) + Second(82596)
    # Nothing is dated without the week, and nothing not decoded is given.
    @test isempty(messages(GPSL1CA(), 13, gps_page_18(; WN = nothing)))
    @test isempty(messages(GPSL1CA(), 13, gps_lnav_data()))
    @test isempty(
        system_messages(GNSSDecoderState(GalileoE6B(), 3); approximate_year = YEAR),
    )
    @test !has_rinex_ephemeris(GNSSDecoderState(GalileoE6B(), 3))

    cnav = messages(
        GPSL5I(),
        3,
        cnav_data(;
            GGTO_ID = 1,
            A_0GGTO = 1.0e-9,
            A_1GGTO = 2.0e-15,
            A_2GGTO = 3.0e-20,
            # At the start of the next week, broadcast in the one before.
            t_GGTO = 0,
            WN_GGTO = GPS_WEEK + 1,
            t_EOP = 0,
            PM_X = 0.2,
            PM_X_dot = -2.6e-4,
            PM_Y = 0.3,
            PM_Y_dot = -1.4e-3,
            ΔUTGPS = -18.2,
            ΔUTGPS_dot = -7.9e-5,
        ),
    )
    ggto, eop = cnav
    # GPS less Galileo time as broadcast, so negated for GAGP (Table 28).
    @test (ggto.type, ggto.message_type) == ("GAGP", "CNVX")
    @test (ggto.a0, ggto.a1, ggto.a2) == (-1.0e-9, -2.0e-15, -3.0e-20)
    @test ggto.reference_epoch == DateTime(2020, 9, 27)
    @test ggto.transmission_time == GPS_TOW - 3600 - 604800
    # The reference time comes without a week. From here, late on the fourth day, second
    # 0 of the next week is nearer than that of this one.
    @test eop isa EarthOrientation
    @test eop.reference_epoch == DateTime(2020, 9, 27)
    @test (eop.xp, eop.yp, eop.dut1) ==
          ((0.2, -2.6e-4, 0.0), (0.3, -1.4e-3, 0.0), (-18.2, -7.9e-5, 0.0))

    galileo = messages(
        GalileoE1B(),
        24,
        galileo_inav_data(;
            a_i0 = 4.5e1,
            a_i1 = 1.5625e-2,
            a_i2 = -3.0517578125e-3,
            SF_1 = true,
            SF_2 = false,
            SF_3 = false,
            SF_4 = false,
            SF_5 = true,
            A_0 = -9.3132257462e-10,
            A_1 = -7.1054273576e-15,
            t_0t = 5.184e5,
            WN_0t = 76,
            A_0G = 1.8626451492e-9,
            A_1G = 8.8817841970e-16,
            t_0G = 5.184e5,
            WN_0G = 12,
        ),
    )
    found = offsets(galileo)
    @test sort(collect(keys(found))) == ["GAGP", "GAUT"]
    # The Galileo week is aligned with the GPS week; its own offset as broadcast.
    @test found["GAGP"].reference_epoch == DateTime(2020, 9, 26)
    @test found["GAGP"].a0 == 1.8626451492e-9
    @test found["GAUT"].message_type == "IFNV"
    nequick = only(filter(m -> m isa NeQuickGIonosphere, galileo))
    @test nequick.coefficients == (4.5e1, 1.5625e-2, -3.0517578125e-3)
    @test nequick.disturbance_flags == 0b10001

    # D1/D2 has no reference epoch, so its offsets count from the start of the week.
    dnav = offsets(
        messages(
            BeiDouB1I(),
            21,
            beidou_dnav_data(;
                A_0UTC = 1e-9,
                A_1UTC = 0.0,
                A_0GPS = 2e-9,
                A_1GPS = 0.0,
                A_0Gal = 3e-9,
                A_1Gal = 0.0,
                A_0GLO = 4e-9,
                A_1GLO = 0.0,
            ),
        ),
    )
    @test Dict(type => m.a0 for (type, m) in dnav) ==
          Dict("BDUT" => 1e-9, "BDGP" => 2e-9, "BDGA" => 3e-9, "BDGL" => 4e-9)
    @test all(m -> m.reference_epoch == DateTime(2019, 12, 29), values(dnav))
    @test all(m -> m.message_type == "D1D2", values(dnav))

    # B-CNAV tags its one offset with the system it is to, 3 for GLONASS.
    bgdim_names = ntuple(i -> Symbol("α_", i), 9)
    b2b(GNSS_ID) = messages(
        BeiDouB2bI(),
        21,
        GNSSDecoder.BeiDouCNAV3Data(;
            WN = BDT_WEEK,
            SOW = BDT_SOW,
            GNSS_ID,
            WN_0BGTO = BDT_WEEK,
            t_0BGTO = 3600,
            A_0BGTO = 1e-9,
            A_1BGTO = 2e-15,
            A_2BGTO = 3e-20,
            NamedTuple{bgdim_names}(ntuple(Float64, 9))...,
        ),
    )
    for (id, type) in (1 => "BDGP", 2 => "BDGA", 3 => "BDGL")
        offset = only(values(offsets(b2b(id))))
        @test (offset.type, offset.a2) == (type, 3e-20)
        @test offset.reference_epoch == DateTime(2019, 12, 29, 1)
    end
    @test isempty(offsets(b2b(0)))
    bdgim = only(filter(m -> m isa BDGIMIonosphere, b2b(0)))
    @test bdgim.coefficients == ntuple(Float64, 9)

    # A 4.02 header takes the leap seconds, and a file all the messages.
    header = add_header_records!(
        RinexNavHeader(),
        decoder_with(GPSL1CA(), 13, gps_page_18());
        approximate_year = YEAR,
        version = 4.02,
    )
    @test header.leap_seconds.count == 18
    @test isempty(header.ionospheric_corrections)
    @test isempty(header.time_system_corrections)
    all_messages = [lnav; cnav; galileo; collect(values(dnav)); b2b(1)]
    body = body_lines(written_lines(RinexNavWriter, header; version = 4.02) do writer
        @test all(m -> write_system_message!(writer, m), all_messages)
    end)
    @test count(startswith('>'), body) == length(all_messages)
end

@testset "everything a set of decoders has decoded is written in one call" begin
    lnav = decoder_with(GPSL1CA(), 13, gps_page_18())
    cnav(; kwargs...) = decoder_with(GPSL5I(), 3, cnav_data(; kwargs...))
    galileo = decoder_with(GalileoE1B(), 24, galileo_inav_data())
    e6b = GNSSDecoderState(GalileoE6B(), 3)
    # The leap seconds of the last decoder reach the header all the same.
    decoders = [cnav(), galileo, e6b, lnav]
    lines = written_lines(RinexNavWriter; version = 4.02) do writer
        @test write_navigation!(writer, decoders; approximate_year = YEAR) == 5
        @test write_navigation!(writer, decoders; approximate_year = YEAR) == 0
        # The alert of the CNAV message is lowered and raised again.
        lowered = cnav(; alert_flag = false)
        @test write_navigation!(writer, lowered; approximate_year = YEAR) == 1
        @test write_navigation!(writer, cnav(); approximate_year = YEAR) == 1
    end
    @test only(filter(l -> label(l) == "LEAP SECONDS", lines))[1:24] ==
          "    18    18  2185     7"
    @test rstrip.(filter(startswith('>'), body_lines(lines))) == [
        "> EPH G03 CNAV",
        "> EPH E24 INAV",
        "> EPH G13 LNAV",
        "> STO G13 LNAV",
        "> ION G13 LNAV",
        "> EPH G03 CNAV",
        "> EPH G03 CNAV",
    ]

    # The version is the writer's: a 3.05 file has the corrections in its header, and no
    # record for CNAV.
    lines = written_lines(RinexNavWriter; version = 3.05) do writer
        @test write_navigation!(writer, decoders; approximate_year = YEAR) == 2
        @test_throws ArgumentError add_header_records!(
            writer,
            lnav;
            approximate_year = YEAR,
        )
    end
    @test count(l -> label(l) == "IONOSPHERIC CORR", lines) == 2
    @test count(l -> label(l) == "TIME SYSTEM CORR", lines) == 1
    # A header on its own does not know the version, which decides what it takes.
    @test_throws UndefKeywordError add_header_records!(
        RinexNavHeader(),
        lnav;
        approximate_year = YEAR,
    )
end

@testset "the records are collected apart from writing them" begin
    # B-CNAV1 keeps its time offsets in a store the decoder overwrites in place.
    bgtos = GNSSDecoder.SlotDictionary{GNSSDecoder.BeiDouB1CBGTO,8}()
    offset(A_0BGTO) = GNSSDecoder.BeiDouB1CBGTO(;
        GNSS_ID = 1,
        WN_0BGTO = BDT_WEEK,
        t_0BGTO = 3600,
        A_0BGTO,
        A_1BGTO = 0.0,
        A_2BGTO = 0.0,
    )
    GNSSDecoder.set!(bgtos, 1, offset(1.0e-9))
    b1c = decoder_with(
        BeiDouB1C_D(),
        21,
        GNSSDecoder.BeiDouCNAV1Data(; WN = BDT_WEEK, HOW = 95, SOH = 100, bgtos),
    )
    lnav = decoder_with(GPSL1CA(), 13, gps_page_18())
    records = navigation_records([b1c, lnav]; approximate_year = YEAR)
    @test records isa NavigationRecords
    @test last.(first.(records.records)) == [21, 13, 13, 13]
    # The decoder goes on before the records are written.
    GNSSDecoder.set!(bgtos, 1, offset(5.0e-9))
    header = RinexNavHeader(; satellite_system = nothing, run_by = "me")
    lines = written_lines(RinexNavWriter, header; version = 4.02) do writer
        @test write_navigation!(writer, records) == 4
        @test write_navigation!(writer, records) == 0
        # Once the header is written the records still go to the file.
        @test write_navigation!(writer, b1c; approximate_year = YEAR) == 1
    end
    offsets = filter(contains("BDGP"), lines)
    @test length(offsets) == 2
    written = lines[findfirst(contains("BDGP"), lines)+1]
    @test parse(Float64, written[24:42]) == 1.0e-9
    # The header keeps what the writer was given and takes the leap seconds.
    @test header.run_by == "me" && header.leap_seconds.count == 18
    @test isnothing(records.header.satellite_system)

    # Records of one version do not go into a file of the other.
    @test_throws ArgumentError write_navigation!(
        RinexNavWriter(IOBuffer(); version = 3.05),
        records,
    )
    # Those of 3.05 bring the corrections, over what the header has of the same kind.
    legacy = navigation_records(lnav; approximate_year = YEAR, version = 3.05)
    @test length(legacy.records) == 1
    header = RinexNavHeader(;
        ionospheric_corrections = [IonosphericCorrection("GPSA", (1.0, 0.0, 0.0, 0.0))],
    )
    written_lines(w -> write_navigation!(w, legacy), RinexNavWriter, header)
    @test [c.type for c in header.ionospheric_corrections] == ["GPSA", "GPSB"]
    @test header.ionospheric_corrections[1].parameters[1] == 1.0244548321e-8
    @test only(header.time_system_corrections).type == "GPUT"
end
