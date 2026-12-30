module RINEXParserGNSSDecoderExt

# The broadcast navigation message is decoded into GNSSDecoder's per-signal
# data types; the conversions below map them onto the records of the RINEX
# navigation files. The orbit and clock come from GNSSDecoder's
# normalised BroadcastEphemeris, the rest of a record from the decoded fields
# of its message: the issue-of-data fields, the packed health words, the group
# delays and the week counts. The decoders hold the broadcast angles in
# radians already, scaled from semicircles with the ICD's truncated π, which
# is what RINEX navigation records give: they pass through.

using Dates: Second, Week
using GNSSDecoder:
    GNSSDecoder,
    GNSSDecoderState,
    get_broadcast_ephemeris,
    get_broadcast_time_of_week,
    get_broadcast_week,
    get_bdgim_parameters,
    get_inter_system_time_offset_parameters,
    get_klobuchar_parameters,
    get_leap_second_parameters,
    get_nequick_g_parameters,
    get_range_accuracy,
    get_signal_type,
    get_utc_parameters
using GNSSSignals: GalileoE5bI, GPST, GST
import RINEXParser:
    rinex_ephemeris,
    has_rinex_ephemeris,
    add_header_records!,
    navigation_records,
    system_messages,
    write_navigation!
using RINEXParser:
    RINEXParser,
    BDGIMIonosphere,
    BeiDouCNAV1Ephemeris,
    BeiDouCNAV2Ephemeris,
    BeiDouCNAV3Ephemeris,
    BeiDouEphemeris,
    EarthOrientation,
    GalileoEphemeris,
    GPSCNAV2Ephemeris,
    GPSCNAVEphemeris,
    GPSEphemeris,
    IonosphericCorrection,
    KlobucharIonosphere,
    LeapSeconds,
    NavigationRecords,
    NeQuickGIonosphere,
    RinexNavHeader,
    RinexNavWriter,
    SystemTimeOffset,
    TimeSystemCorrection,
    galileo_data_sources,
    galileo_sv_health,
    ionosphere_time_mark,
    navigation_times

# The messages every version has an ephemeris record for.
const GPSData = GNSSDecoder.GPSLNAVData
const GalileoData = Union{GNSSDecoder.GalileoINAVData,GNSSDecoder.GalileoFNAVData}
const BeiDouData = GNSSDecoder.BeiDouDNAVData
# And those whose record came with RINEX 4.
const AnyGPSCNAVData = Union{GNSSDecoder.GPSCNAVData,GNSSDecoder.GPSCNAV2Data}
const AnyBeiDouCNAVData = Union{
    GNSSDecoder.BeiDouCNAV1Data,
    GNSSDecoder.BeiDouCNAV2Data,
    GNSSDecoder.BeiDouCNAV3Data,
}
const LegacyDecoder = GNSSDecoderState{<:Union{GPSData,GalileoData,BeiDouData}}
const CNAVDecoder = GNSSDecoderState{<:Union{AnyGPSCNAVData,AnyBeiDouCNAVData}}

# The satellite system of a decoder's message, as the letter RINEX names it
# by: that of the signal the decoder is on, which the GNSSSignals extension
# reads off its constellation.
satellite_system_of(decoder) = RINEXParser.satellite_system(get_signal_type(decoder))

in_version_4(version) = RINEXParser.is_version_4(RINEXParser.check_version(version))

# Galileo E6-B broadcasts no ephemeris at all.
function has_rinex_ephemeris(
    decoder::GNSSDecoderState;
    version::Real = RINEXParser.DEFAULT_VERSION,
)
    has_cnav = in_version_4(version)
    decoder isa LegacyDecoder || (has_cnav && decoder isa CNAVDecoder)
end

function rinex_ephemeris(
    decoder::GNSSDecoderState;
    approximate_year::Integer,
    version::Real = RINEXParser.DEFAULT_VERSION,
)
    has_rinex_ephemeris(decoder; version) || return nothing
    ephemeris_record(decoder, approximate_year)
end

# The week, transmission time and reference times of a record, or `nothing`
# before the message has dated itself with a week.
function record_times(decoder, ephemeris, approximate_year)
    week = get_broadcast_week(decoder; approximate_year)
    isnothing(week) && return nothing
    navigation_times(
        satellite_system_of(decoder);
        week,
        transmission_time = get_broadcast_time_of_week(decoder),
        toe = ephemeris.t_0e,
        toc = ephemeris.t_0c,
    )
end

# The orbit and clock of a record, from GNSSDecoder's normalised ephemeris,
# which holds a Keplerian message's elements as broadcast under one name
# whatever its ICD calls them. It holds the semi-major axis rather than its
# root, and the root of the square of a Float64 is that Float64 again, so
# `sqrt_a` is the broadcast √A to the bit.
orbit_and_clock(ephemeris) = (;
    af0 = ephemeris.a_f0,
    af1 = ephemeris.a_f1,
    af2 = ephemeris.a_f2,
    crs = ephemeris.C_rs,
    deltan = ephemeris.Δn_0,
    m0 = ephemeris.M_0,
    cuc = ephemeris.C_uc,
    e = ephemeris.e,
    cus = ephemeris.C_us,
    sqrt_a = sqrt(ephemeris.A),
    toe = ephemeris.t_0e,
    cic = ephemeris.C_ic,
    omega0 = ephemeris.Ω_0,
    cis = ephemeris.C_is,
    i0 = ephemeris.i_0,
    crc = ephemeris.C_rc,
    omega = ephemeris.ω,
    omegadot = ephemeris.Ω_dot,
    idot = ephemeris.i_dot,
)

# A record exists once the message's ephemeris is complete, which
# get_broadcast_ephemeris answers by returning it; the decoder's time anchor,
# which positioning also needs, does not matter to a navigation file.
function ephemeris_record(decoder::GNSSDecoderState{<:GPSData}, approximate_year)
    ephemeris = get_broadcast_ephemeris(decoder)
    isnothing(ephemeris) && return nothing
    times = record_times(decoder, ephemeris, approximate_year)
    isnothing(times) && return nothing
    data = decoder.data
    GPSEphemeris(;
        prn = decoder.prn,
        toc = times.toc,
        orbit_and_clock(ephemeris)...,
        iode = data.IODE_subframe2,
        codes_on_l2 = something(data.code_on_L2, 0),
        week = times.week,
        l2p_data_flag = something(data.L2_P_data_flag, false) ? 1 : 0,
        sv_accuracy = accuracy_meters(decoder, USE_AT_OWN_RISK),
        sv_health = data.sv_health,
        tgd = data.T_GD,
        iodc = data.IODC,
        transmission_time = times.transmission_time,
        # The broadcast curve-fit flag only distinguishes the nominal four-hour
        # interval from a longer one; six hours is the extended value the
        # constellation uses (IS-GPS-200N Table 20-XII).
        fit_interval = something(data.fit_interval, false) ? 6.0 : 4.0,
    )
end

# The broadcast range accuracy in meters, GNSSDecoder's nominal value of the
# index, with GPS's roundings to 2.8, 5.7 and 11.3 m, which RINEX asks for too.
# Where the satellite predicts none, GNSSDecoder reports `Inf` and RINEX a
# value of its own: for GPS and BDS 8192 m, "use at own risk", the 2^(N-2) of
# index 15 (Tables A6 and A14); for Galileo -1, "NAPA / unknown" (Table A8).
const USE_AT_OWN_RISK = 8192.0
const NO_ACCURACY_PREDICTION = -1.0
function accuracy_meters(decoder, no_prediction)
    accuracy = get_range_accuracy(decoder)
    isnothing(accuracy) || isinf(accuracy) ? no_prediction : accuracy
end

# The broadcast health and data-validity fields as the plain integers the
# RINEX bit fields are packed from. A signal whose status a message does not
# carry is reported healthy and valid, which is what a RINEX file from a
# receiver tracking only that one band says too.
status_bits(status, healthy) = Int(something(status, healthy))
signal_health_bits(status) = status_bits(status, GNSSDecoder.signal_ok)
data_validity_bits(status) = status_bits(status, GNSSDecoder.navigation_data_valid)

# An I/NAV message carries the E1-B and E5b health, an F/NAV message the E5a
# health (RINEX 3.05 Table A8).
galileo_health(data::GNSSDecoder.GalileoINAVData) = galileo_sv_health(;
    e1b_dvs = data_validity_bits(data.E1B_DVS),
    e1b_hs = signal_health_bits(data.E1B_SHS),
    e5b_dvs = data_validity_bits(data.E5b_DVS),
    e5b_hs = signal_health_bits(data.E5b_SHS),
)
galileo_health(data::GNSSDecoder.GalileoFNAVData) = galileo_sv_health(;
    e5a_dvs = data_validity_bits(data.E5a_DVS),
    e5a_hs = signal_health_bits(data.E5a_SHS),
)

# E1-B and E5b both broadcast I/NAV into the same data type, so the signal a
# record was decoded from is told apart by the decoder's signal. The source
# keys a record's identity, so the I/NAV and F/NAV messages of one satellite
# stay the separate records RINEX requires.
galileo_sources(decoder::GNSSDecoderState{<:GNSSDecoder.GalileoINAVData}) =
    get_signal_type(decoder) <: GalileoE5bI ? galileo_data_sources(; inav_e5b = true) :
    galileo_data_sources(; inav_e1b = true)
galileo_sources(::GNSSDecoderState{<:GNSSDecoder.GalileoFNAVData}) =
    galileo_data_sources(; fnav_e5a = true)

# I/NAV broadcasts the group delay of both Galileo band pairs, F/NAV only the
# E5a/E1 one; RINEX leaves the term a message does not carry at zero.
galileo_bgd_e5b_e1(data::GNSSDecoder.GalileoINAVData) = data.BGD_E1_E5b
galileo_bgd_e5b_e1(::GNSSDecoder.GalileoFNAVData) = 0.0

function ephemeris_record(decoder::GNSSDecoderState{<:GalileoData}, approximate_year)
    ephemeris = get_broadcast_ephemeris(decoder)
    isnothing(ephemeris) && return nothing
    times = record_times(decoder, ephemeris, approximate_year)
    isnothing(times) && return nothing
    data = decoder.data
    GalileoEphemeris(;
        prn = decoder.prn,
        toc = times.toc,
        orbit_and_clock(ephemeris)...,
        iodnav = data.IOD_nav1,
        data_sources = galileo_sources(decoder),
        week = times.week,
        # The SISA of the band pair the message states its clock for: E1-E5b
        # on I/NAV, E1-E5a on F/NAV.
        sisa = accuracy_meters(decoder, NO_ACCURACY_PREDICTION),
        sv_health = galileo_health(data),
        bgd_e5a_e1 = data.BGD_E1_E5a,
        bgd_e5b_e1 = galileo_bgd_e5b_e1(data),
        transmission_time = times.transmission_time,
    )
end

function ephemeris_record(decoder::GNSSDecoderState{<:BeiDouData}, approximate_year)
    ephemeris = get_broadcast_ephemeris(decoder)
    isnothing(ephemeris) && return nothing
    # Every time of a BDS record is BDT: seconds of the BDT week, and the
    # calendar epoch they make with the week is BDT's too.
    times = record_times(decoder, ephemeris, approximate_year)
    isnothing(times) && return nothing
    data = decoder.data
    BeiDouEphemeris(;
        prn = decoder.prn,
        toc = times.toc,
        orbit_and_clock(ephemeris)...,
        aode = data.AODE,
        week = times.week,
        sv_accuracy = accuracy_meters(decoder, USE_AT_OWN_RISK),
        sath1 = data.SatH1,
        tgd1_b1_b3 = data.T_GD1,
        tgd2_b2_b3 = data.T_GD2,
        transmission_time = times.transmission_time,
        aodc = data.AODC,
    )
end

# ─────────────────────────────────────────────────────────────────────────
# The CNAV messages, whose records came with RINEX 4

# The quasi-Keplerian orbit and the clock, as `orbit_and_clock` gives the Keplerian
# ones. GNSSDecoder states the semi-major axis and the rate of right ascension whole
# rather than off their reference values, as RINEX does.
cnav_orbit_and_clock(ephemeris) = (;
    af0 = ephemeris.a_f0,
    af1 = ephemeris.a_f1,
    af2 = ephemeris.a_f2,
    adot = ephemeris.A_dot,
    crs = ephemeris.C_rs,
    deltan0 = ephemeris.Δn_0,
    m0 = ephemeris.M_0,
    cuc = ephemeris.C_uc,
    e = ephemeris.e,
    cus = ephemeris.C_us,
    sqrt_a0 = sqrt(ephemeris.A),
    cic = ephemeris.C_ic,
    omega0 = ephemeris.Ω_0,
    cis = ephemeris.C_is,
    i0 = ephemeris.i_0,
    crc = ephemeris.C_rc,
    omega = ephemeris.ω,
    omegadot = ephemeris.Ω_dot,
    idot = ephemeris.i_dot,
    deltan0_dot = ephemeris.Δn_0_dot,
)

# The epoch and transmission time of a CNAV record, which counts the transmission
# from the week of its epoch, toc, and has no field for a week.
function cnav_record_times(decoder, ephemeris, approximate_year)
    (; toc, transmission_time) = @something(
        record_times(decoder, (; t_0e = ephemeris.t_0c, ephemeris.t_0c), approximate_year),
        return nothing
    )
    (; toc, transmission_time)
end

# The fields of a record its message sends apart from the orbit and clock, some of
# them minutes apart. The record has no blank for them, so it waits for all.
all_decoded(fields::NamedTuple) = !any(isnothing, values(fields))

# `WN_op` is broadcast in 8 bits, and is a week near the one it is broadcast in.
prediction_week(WN_op, week) = week - (mod(week - WN_op + 128, 256) - 128)

flag_bit(flag, position) = Int(something(flag, false)) << position

function gps_cnav_fields(data, sv_health)
    (;
        top = data.t_op,
        urai_ned0 = data.URA_NED0_index,
        urai_ned1 = data.URA_NED1_index,
        urai_ed = data.URA_ED_index,
        sv_health,
        tgd = data.T_GD,
        urai_ned2 = data.URA_NED2_index,
        isc_l1ca = data.ISC_L1CA,
        isc_l2c = data.ISC_L2C,
        isc_l5i5 = data.ISC_L5I5,
        isc_l5q5 = data.ISC_L5Q5,
        week_op = data.WN_op,
    )
end

function ephemeris_record(decoder::GNSSDecoderState{<:AnyGPSCNAVData}, approximate_year)
    ephemeris = get_broadcast_ephemeris(decoder)
    isnothing(ephemeris) && return nothing
    # The record has one epoch for both, which the ICDs require to be the same
    # (IS-GPS-200 section 30.3.4.4).
    ephemeris.t_0e == ephemeris.t_0c || return nothing
    times = cnav_record_times(decoder, ephemeris, approximate_year)
    isnothing(times) && return nothing
    fields = gps_cnav_fields(decoder.data)
    all_decoded(fields) || return nothing
    week = something(get_broadcast_week(decoder; approximate_year))
    gps_cnav_type(decoder.data)(;
        prn = decoder.prn,
        times...,
        cnav_orbit_and_clock(ephemeris)...,
        fields...,
        week_op = prediction_week(fields.week_op, week),
        flags = gps_flags(decoder.data),
    )
end

gps_cnav_type(::GNSSDecoder.GPSCNAVData) = GPSCNAVEphemeris
gps_cnav_type(::GNSSDecoder.GPSCNAV2Data) = GPSCNAV2Ephemeris

function gps_cnav_fields(data::GNSSDecoder.GPSCNAVData)
    health = (data.l1_health, data.l2_health, data.l5_health)
    any(isnothing, health) && return (; health = nothing)
    l1, l2, l5 = health
    gps_cnav_fields(data, Int(l1) << 2 | Int(l2) << 1 | Int(l5))
end
function gps_cnav_fields(data::GNSSDecoder.GPSCNAV2Data)
    health = data.l1c_health
    (;
        gps_cnav_fields(data, isnothing(health) ? nothing : Int(health))...,
        isc_l1cd = data.ISC_L1CD,
        isc_l1cp = data.ISC_L1CP,
    )
end

gps_flags(data::GNSSDecoder.GPSCNAVData) =
    flag_bit(data.integrity_status_flag, 0) | flag_bit(data.l2c_phasing, 1) |
    flag_bit(data.alert_flag, 2)
gps_flags(data::GNSSDecoder.GPSCNAV2Data) = flag_bit(data.integrity_status_flag, 0)

function ephemeris_record(decoder::GNSSDecoderState{<:AnyBeiDouCNAVData}, approximate_year)
    ephemeris = get_broadcast_ephemeris(decoder)
    isnothing(ephemeris) && return nothing
    times = cnav_record_times(decoder, ephemeris, approximate_year)
    isnothing(times) && return nothing
    data = decoder.data
    fields = (;
        sat_type = data.SatType,
        top = data.t_op,
        sisai_oe = data.SISAI_oe,
        sisai_ocb = data.SISAI_ocb,
        sisai_oc1 = data.SISAI_oc1,
        sisai_oc2 = data.SISAI_oc2,
        sismai = data.SISMAI,
        sv_health = data.HS,
        beidou_message_fields(data)...,
    )
    all_decoded(fields) || return nothing
    beidou_cnav_type(data)(;
        prn = decoder.prn,
        times...,
        cnav_orbit_and_clock(ephemeris)...,
        toe = ephemeris.t_0e,
        fields...,
    )
end

beidou_cnav_type(::GNSSDecoder.BeiDouCNAV1Data) = BeiDouCNAV1Ephemeris
beidou_cnav_type(::GNSSDecoder.BeiDouCNAV2Data) = BeiDouCNAV2Ephemeris
beidou_cnav_type(::GNSSDecoder.BeiDouCNAV3Data) = BeiDouCNAV3Ephemeris

# Flags as one number, the first the highest bit; `nothing` until all are decoded.
packed_bits(flags...) =
    any(isnothing, flags) ? nothing :
    foldl((bits, flag) -> bits << 1 | Int(flag), flags; init = 0)

beidou_message_fields(data::GNSSDecoder.BeiDouCNAV1Data) = (;
    isc_b1cd = data.ISC_B1Cd,
    tgd_b1cp = data.T_GDB1Cp,
    tgd_b2ap = data.T_GDB2ap,
    integrity_flags = packed_bits(data.DIF, data.SIF, data.AIF),
    iodc = data.IODC,
    iode = data.IODE,
)
beidou_message_fields(data::GNSSDecoder.BeiDouCNAV2Data) = (;
    isc_b2ad = data.ISC_B2ad,
    tgd_b1cp = data.T_GDB1Cp,
    tgd_b2ap = data.T_GDB2ap,
    integrity_flags = packed_bits(
        data.DIF_B2a,
        data.SIF_B2a,
        data.AIF_B2a,
        data.DIF_B1C,
        data.SIF_B1C,
        data.AIF_B1C,
    ),
    iodc = data.IODC,
    iode = data.IODE,
)
beidou_message_fields(data::GNSSDecoder.BeiDouCNAV3Data) = (;
    integrity_flags = packed_bits(data.DIF_I, data.SIF_I, data.AIF_I),
    tgd_b2bi = data.T_GDB2bI,
)

# ─────────────────────────────────────────────────────────────────────────
# Navigation-file header

# Every GPS, Galileo and BDS message carries header records, whether RINEX
# 3.05 has a record for its ephemeris or not: the records are the same
# whichever message broadcast them. A RINEX 4 header has the leap seconds only;
# `system_messages` gives the rest.
function add_header_records!(
    header::RinexNavHeader,
    decoder::GNSSDecoderState;
    approximate_year::Integer,
    version::Real,
)
    if !in_version_4(version)
        for correction in ionospheric_corrections(decoder)
            RINEXParser.add_ionospheric_correction!(header, correction)
        end
        for correction in time_system_corrections(decoder, approximate_year)
            RINEXParser.add_time_system_correction!(header, correction)
        end
    end
    RINEXParser.add_leap_seconds!(header, broadcast_leap_seconds(decoder, approximate_year))
    header
end
function add_header_records!(
    writer::RinexNavWriter,
    decoder::GNSSDecoderState;
    approximate_year::Integer,
)
    RINEXParser.check_header_unwritten(writer)
    add_header_records!(writer.header, decoder; approximate_year, writer.version)
end

# The satellite a header record was broadcast by, as RINEX names it.
broadcasting_satellite(decoder) =
    RINEXParser.satellite_id(satellite_system_of(decoder), decoder.prn)

# Klobuchar (GPS, BDS D1/D2) and NeQuick-G (Galileo) coefficients the satellite
# has broadcast, as GNSSDecoder reads them: a whole set or none. RINEX 3.05 has
# no record for the BDGIM coefficients of the BDS B-CNAV messages.
function klobuchar_corrections(decoder, alpha, beta; kwargs...)
    parameters = get_klobuchar_parameters(decoder)
    isnothing(parameters) && return IonosphericCorrection[]
    (; α_0, α_1, α_2, α_3, β_0, β_1, β_2, β_3) = parameters
    [
        IonosphericCorrection(alpha, (α_0, α_1, α_2, α_3); kwargs...),
        IonosphericCorrection(beta, (β_0, β_1, β_2, β_3); kwargs...),
    ]
end
function ionospheric_corrections(decoder)
    satellite_system = satellite_system_of(decoder)
    satellite_system == 'G' && return klobuchar_corrections(decoder, "GPSA", "GPSB")
    satellite_system == 'E' && return nequick_g_corrections(decoder)
    # RINEX 3.05 Table A5 makes the time mark and the satellite mandatory for
    # BDS. Both describe the transmission, so a message that has not reported
    # its second of week yet cannot carry them.
    time_of_week = get_broadcast_time_of_week(decoder)
    isnothing(time_of_week) && return IonosphericCorrection[]
    klobuchar_corrections(
        decoder,
        "BDSA",
        "BDSB";
        time_mark = ionosphere_time_mark(time_of_week),
        prn = decoder.prn,
    )
end
function nequick_g_corrections(decoder)
    parameters = get_nequick_g_parameters(decoder)
    isnothing(parameters) && return IonosphericCorrection[]
    [IonosphericCorrection("GAL", (parameters.a_i0, parameters.a_i1, parameters.a_i2))]
end

# GNSSDecoder resolves every truncated reference week onto the continuous week
# of the message's own count; a header record counts Galileo's aligned with the
# GPS week.
header_week(decoder, week) =
    first(RINEXParser.record_week(satellite_system_of(decoder), week))

const UTC_CORRECTION_TYPES = Dict('G' => "GPUT", 'E' => "GAUT", 'C' => "BDUT")

# The system's offset from UTC, and Galileo's from GPS time, GAGP since RINEX
# 3.04, which retired the GPGA label for the same value. RINEX 3.05 records
# the linear polynomial only, so the A_2 of the CNAV-family messages, a drift
# rate of at most 2^-53 s/s², is left out. BDS broadcasts its offsets to GPS
# and Galileo time too, which RINEX 3.05 has no label for.
function time_system_corrections(decoder, approximate_year)
    corrections = TimeSystemCorrection[]
    utc = get_utc_parameters(decoder; approximate_year)
    if !isnothing(utc)
        # BDS D1/D2 broadcasts no reference epoch for its UTC offset, so the
        # record's reference time is zero of the current BDT week.
        reference_time, reference_week = if isnothing(utc.WN_0)
            0, something(get_broadcast_week(decoder; approximate_year))
        else
            something(utc.t_0), utc.WN_0
        end
        push!(
            corrections,
            TimeSystemCorrection(
                UTC_CORRECTION_TYPES[satellite_system_of(decoder)],
                utc.A_0,
                utc.A_1,
                reference_time,
                header_week(decoder, reference_week);
                satellite_id = broadcasting_satellite(decoder),
            ),
        )
    end
    ggto = galileo_gps_time_offset(decoder)
    isnothing(ggto) || push!(corrections, ggto)
    corrections
end

# GAGP is Galileo minus GPS time. GNSSDecoder states an offset as the
# broadcasting system's time minus the target's, so Galileo's GGTO toward GPS
# time is written as broadcast and GPS CNAV's and CNAV-2's toward Galileo time
# negated, as RINEX 3.05 Table A5 says (a0 = -A0GGTO, a1 = -A1GGTO).
function galileo_gps_time_offset(decoder)
    satellite_system = satellite_system_of(decoder)
    satellite_system == 'E' && return gagp_correction(
        decoder,
        get_inter_system_time_offset_parameters(decoder, GPST()),
        1,
    )
    satellite_system == 'G' && return gagp_correction(
        decoder,
        get_inter_system_time_offset_parameters(decoder, GST()),
        -1,
    )
    nothing
end

function gagp_correction(decoder, offset, sign)
    isnothing(offset) && return nothing
    TimeSystemCorrection(
        "GAGP",
        sign * offset.A_0,
        sign * offset.A_1,
        something(offset.t_0),
        header_week(decoder, something(offset.WN_0));
        satellite_id = broadcasting_satellite(decoder),
    )
end

# The broadcast leap seconds: the current count, the count after the next
# event, and the week and day it falls on. GPS and Galileo count them alike,
# as a blank time system is read. BDS counts BDT - UTC, 14 s fewer, and its
# week and day from the BDT epoch, so its record names `"BDT"`.
function broadcast_leap_seconds(decoder, approximate_year)
    parameters = get_leap_second_parameters(decoder; approximate_year)
    isnothing(parameters) && return nothing
    satellite_system = satellite_system_of(decoder)
    LeapSeconds(
        parameters.leap_seconds;
        future_count = parameters.leap_seconds_after_event,
        week = header_week(decoder, parameters.event_week),
        day = day_number(satellite_system, parameters.event_day),
        time_system = satellite_system == 'C' ? "BDT" : "",
    )
end

# GNSSDecoder counts the event's day from 0, Sunday, on every system; RINEX
# 3.05 writes the day number as broadcast, 1-7 for GPS and Galileo and 0-6 for
# BDS (Table A5).
day_number(satellite_system, event_day) =
    satellite_system == 'C' ? event_day : event_day + 1

# ─────────────────────────────────────────────────────────────────────────
# The system messages of a RINEX 4 navigation file

function system_messages(decoder::GNSSDecoderState; approximate_year::Integer)
    messages = RINEXParser.SystemMessage[]
    week = get_broadcast_week(decoder; approximate_year)
    time_of_week = get_broadcast_time_of_week(decoder)
    # Every record is dated by its transmission.
    (isnothing(week) || isnothing(time_of_week)) && return messages
    source = (;
        satellite_system = satellite_system_of(decoder),
        prn = decoder.prn,
        message_type = system_message_type(decoder.data),
    )
    broadcast = (; week, time_of_week = Int(time_of_week))
    add_time_offsets!(messages, decoder, source, broadcast, approximate_year)
    add_earth_orientation!(messages, decoder.data, source, broadcast)
    add_ionosphere!(messages, decoder, source, broadcast)
    messages
end
# Galileo E6-B broadcasts corrections only.
system_messages(
    ::GNSSDecoderState{<:GNSSDecoder.GalileoE6BData};
    approximate_year::Integer,
) = RINEXParser.SystemMessage[]

# The message as the system records name it (Table 21).
system_message_type(::GPSData) = "LNAV"
system_message_type(::GalileoData) = "IFNV"
system_message_type(::BeiDouData) = "D1D2"
system_message_type(::Union{AnyGPSCNAVData,AnyBeiDouCNAVData}) = "CNVX"

# The calendar time of a week and seconds of week the system counts itself.
function system_time(source, week, time_of_week)
    record_week, origin = RINEXParser.record_week(source.satellite_system, week)
    origin + Week(record_week) + Second(time_of_week)
end

# The time a record refers to and that of its transmission, which RINEX counts from
# the start of the week the reference time falls in.
reference_times(source, broadcast, week, time_of_week) = (;
    reference_epoch = system_time(source, week, time_of_week),
    transmission_time = broadcast.time_of_week +
                        (broadcast.week - week) * RINEXParser.SECONDS_PER_WEEK,
)

# An offset of `(WN_0, t_0)`, `sign` turning it into the direction of `type`. BDS D1/D2
# broadcasts no reference epoch: its offsets count from the start of the week.
function time_offset(source, broadcast, type, offset, sign = 1)
    times = reference_times(
        source,
        broadcast,
        something(offset.WN_0, broadcast.week),
        something(offset.t_0, 0),
    )
    SystemTimeOffset(;
        source...,
        type,
        times...,
        a0 = sign * offset.A_0,
        a1 = sign * offset.A_1,
        a2 = sign * offset.A_2,
    )
end

function add_time_offsets!(messages, decoder, source, broadcast, approximate_year)
    add!(type, offset, sign = 1) =
        isnothing(offset) ||
        push!(messages, time_offset(source, broadcast, type, offset, sign))
    satellite_system = source.satellite_system
    utc = get_utc_parameters(decoder; approximate_year)
    add!(UTC_CORRECTION_TYPES[satellite_system], utc)
    if satellite_system == 'G'
        # GPS broadcasts GPS less Galileo time, the label the opposite (Table 28).
        add!("GAGP", get_inter_system_time_offset_parameters(decoder, GST()), -1)
    elseif satellite_system == 'E'
        add!("GAGP", get_inter_system_time_offset_parameters(decoder, GPST()))
    else
        add!("BDGP", get_inter_system_time_offset_parameters(decoder, GPST()))
        add!("BDGA", get_inter_system_time_offset_parameters(decoder, GST()))
        add!("BDGL", glonass_time_offset(decoder.data, broadcast.week))
    end
    messages
end

# GNSSDecoder keeps BDS's offset to GLONASS time on the decoded data, as GNSSSignals
# has no GLONASS time system to ask for it by.
const GLONASS_ID = 3
glonass_time_offset(data::BeiDouData, week) =
    isnothing(data.A_0GLO) || isnothing(data.A_1GLO) ? nothing :
    (; A_0 = data.A_0GLO, A_1 = data.A_1GLO, A_2 = 0.0, t_0 = nothing, WN_0 = nothing)
function glonass_time_offset(data::GNSSDecoder.BeiDouCNAV1Data, week)
    isnothing(data.bgtos) && return nothing
    for (id, offset) in pairs(data.bgtos)
        id == GLONASS_ID && return bgto_offset(offset, week)
    end
    nothing
end
glonass_time_offset(
    data::Union{GNSSDecoder.BeiDouCNAV2Data,GNSSDecoder.BeiDouCNAV3Data},
    week,
) = data.GNSS_ID == GLONASS_ID ? bgto_offset(data, week) : nothing
function bgto_offset(offset, week)
    (; A_0BGTO, A_1BGTO, A_2BGTO, t_0BGTO, WN_0BGTO) = offset
    any(isnothing, (A_0BGTO, A_1BGTO, A_2BGTO, t_0BGTO, WN_0BGTO)) && return nothing
    # 13 bits, as the week itself is broadcast.
    WN_0 = week - (mod(week - WN_0BGTO + 4096, 8192) - 4096)
    (; A_0 = A_0BGTO, A_1 = A_1BGTO, A_2 = A_2BGTO, t_0 = t_0BGTO, WN_0)
end

# The Earth orientation of the CNAV messages. GPS states UT1 less GPS time, BDS UT1
# less UTC, and RINEX takes either as broadcast (Table A34).
add_earth_orientation!(messages, data, source, broadcast) = messages
add_earth_orientation!(messages, data::AnyGPSCNAVData, source, broadcast) =
    add_earth_orientation!(messages, data, source, broadcast, data.ΔUTGPS, data.ΔUTGPS_dot)
add_earth_orientation!(messages, data::AnyBeiDouCNAVData, source, broadcast) =
    add_earth_orientation!(messages, data, source, broadcast, data.ΔUT1, data.ΔUT1_dot)
function add_earth_orientation!(messages, data, source, broadcast, dut1, dut1_dot)
    (; t_EOP, PM_X, PM_X_dot, PM_Y, PM_Y_dot) = data
    any(isnothing, (t_EOP, PM_X, PM_X_dot, PM_Y, PM_Y_dot, dut1, dut1_dot)) &&
        return messages
    # Broadcast without a week, so in the one that puts it nearest the broadcast.
    week = RINEXParser.reference_week(broadcast.week, broadcast.time_of_week, t_EOP)
    push!(
        messages,
        EarthOrientation(;
            source...,
            reference_times(source, broadcast, week, t_EOP)...,
            xp = (PM_X, PM_X_dot, 0.0),
            yp = (PM_Y, PM_Y_dot, 0.0),
            dut1 = (dut1, dut1_dot, 0.0),
        ),
    )
end

function add_ionosphere!(messages, decoder, source, broadcast)
    transmission_epoch = system_time(source, broadcast.week, broadcast.time_of_week)
    prn = decoder.prn
    klobuchar = get_klobuchar_parameters(decoder)
    if !isnothing(klobuchar)
        (; α_0, α_1, α_2, α_3, β_0, β_1, β_2, β_3) = klobuchar
        alpha, beta = (α_0, α_1, α_2, α_3), (β_0, β_1, β_2, β_3)
        push!(messages, KlobucharIonosphere(; source..., transmission_epoch, alpha, beta))
    end
    nequick = get_nequick_g_parameters(decoder)
    if !isnothing(nequick)
        coefficients = (nequick.a_i0, nequick.a_i1, nequick.a_i2)
        disturbance_flags = disturbance_bits(decoder.data)
        push!(
            messages,
            NeQuickGIonosphere(; prn, transmission_epoch, coefficients, disturbance_flags),
        )
    end
    bdgim = get_bdgim_parameters(decoder)
    if !isnothing(bdgim)
        coefficients = ntuple(i -> getfield(bdgim, i), Val(9))
        push!(messages, BDGIMIonosphere(; prn, transmission_epoch, coefficients))
    end
    messages
end

# Region 1 the highest of the five bits (Table A36).
disturbance_bits(data::GalileoData) =
    packed_bits(data.SF_1, data.SF_2, data.SF_3, data.SF_4, data.SF_5)

# ─────────────────────────────────────────────────────────────────────────
# Everything a decoder has for a navigation file

navigation_records(
    decoder::GNSSDecoderState;
    approximate_year::Integer,
    version::Real = RINEXParser.DEFAULT_VERSION,
) = navigation_records((decoder,); approximate_year, version)
function navigation_records(
    decoders;
    approximate_year::Integer,
    version::Real = RINEXParser.DEFAULT_VERSION,
)
    header = RinexNavHeader()
    records = Pair{Any,Any}[]
    for decoder in decoders
        add_header_records!(header, decoder; approximate_year, version)
        source = (get_signal_type(decoder), decoder.prn)
        ephemeris = rinex_ephemeris(decoder; approximate_year, version)
        isnothing(ephemeris) || push!(records, source => ephemeris)
        in_version_4(version) || continue
        for message in system_messages(decoder; approximate_year)
            push!(records, source => message)
        end
    end
    NavigationRecords(version, header, records)
end

write_navigation!(writer::RinexNavWriter, decoders; approximate_year::Integer) =
    write_navigation!(
        writer,
        navigation_records(decoders; approximate_year, writer.version),
    )

end # module RINEXParserGNSSDecoderExt
