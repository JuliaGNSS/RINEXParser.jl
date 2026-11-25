module RINEXParserGNSSDecoderExt

# The broadcast navigation message is decoded into GNSSDecoder's per-signal
# data types; the conversions below map them onto the records of the RINEX
# 3.05 navigation files. The orbit and clock come from GNSSDecoder's
# normalised BroadcastEphemeris, the rest of a record from the decoded fields
# of its message: the issue-of-data fields, the packed health words, the group
# delays and the week counts. The decoders hold the broadcast angles in
# radians already, scaled from semicircles with the ICD's truncated π, which
# is what RINEX navigation records give: they pass through.

using GNSSDecoder:
    GNSSDecoder,
    GNSSDecoderState,
    get_broadcast_ephemeris,
    get_broadcast_time_of_week,
    get_broadcast_week,
    get_inter_system_time_offset_parameters,
    get_klobuchar_parameters,
    get_leap_second_parameters,
    get_nequick_g_parameters,
    get_range_accuracy,
    get_signal_type,
    get_utc_parameters
using GNSSSignals: GalileoE5bI, GPST, GST
import RINEXParser: rinex_ephemeris, has_rinex_ephemeris, add_header_records!
using RINEXParser:
    RINEXParser,
    BeiDouEphemeris,
    GalileoEphemeris,
    GPSEphemeris,
    IonosphericCorrection,
    LeapSeconds,
    RinexNavHeader,
    TimeSystemCorrection,
    galileo_data_sources,
    galileo_sv_health,
    ionosphere_time_mark,
    navigation_times

# The messages RINEX 3.05 has an ephemeris record for.
const GPSData = GNSSDecoder.GPSLNAVData
const GalileoData = Union{GNSSDecoder.GalileoINAVData,GNSSDecoder.GalileoFNAVData}
const BeiDouData = GNSSDecoder.BeiDouDNAVData

# The satellite system of a decoder's message, as the letter RINEX names it
# by: that of the signal the decoder is on, which the GNSSSignals extension
# reads off its constellation.
satellite_system_of(decoder) = RINEXParser.satellite_system(get_signal_type(decoder))

# Messages RINEX 3.05 has a record for, and every other one.
has_rinex_ephemeris(::GNSSDecoderState) = false
has_rinex_ephemeris(::GNSSDecoderState{<:Union{GPSData,GalileoData,BeiDouData}}) = true

rinex_ephemeris(::GNSSDecoderState; approximate_year::Integer) = nothing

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
function rinex_ephemeris(decoder::GNSSDecoderState{<:GPSData}; approximate_year::Integer)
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

function rinex_ephemeris(
    decoder::GNSSDecoderState{<:GalileoData};
    approximate_year::Integer,
)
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

function rinex_ephemeris(decoder::GNSSDecoderState{<:BeiDouData}; approximate_year::Integer)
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
# Navigation-file header

# Every GPS, Galileo and BDS message carries header records, whether RINEX
# 3.05 has a record for its ephemeris or not: the records are the same
# whichever message broadcast them.
function add_header_records!(
    header::RinexNavHeader,
    decoder::GNSSDecoderState;
    approximate_year::Integer,
)
    for correction in ionospheric_corrections(decoder)
        replace_record!(header.ionospheric_corrections, correction, ionospheric_key)
    end
    for correction in time_system_corrections(decoder, approximate_year)
        keep_preferred!(header.time_system_corrections, correction)
    end
    leap_seconds = broadcast_leap_seconds(decoder, approximate_year)
    preferred_leap_seconds(header.leap_seconds, leap_seconds) &&
        (header.leap_seconds = leap_seconds)
    header
end

# An ionospheric record replaces the one of the same `key`. The coefficients
# carry no reference epoch to tell the newer set by, so the one collected last
# is written.
function replace_record!(records, record, key)
    index = findfirst(r -> key(r) == key(record), records)
    isnothing(index) ? push!(records, record) : (records[index] = record)
    records
end

# BDS broadcasts several sets a day, told apart by when and by which
# satellite they were transmitted.
ionospheric_key(correction) = (correction.type, correction.time_mark, correction.prn)

# A time-system correction replaces the one of its type only if it is at least
# as preferable, so the record written does not depend on the order the
# decoders come in. For GAGP, Galileo's own GGTO is preferred over the one GPS
# CNAV and CNAV-2 broadcast toward Galileo, whatever their epochs, as
# PositionVelocityTime prefers it: its accuracy is the one an ICD specifies.
# Then the later reference epoch is, the newest broadcast; BDS D1/D2 broadcasts
# no UTC reference epoch, and its record's, zero of the decoder's week, ranks
# by that week.
function keep_preferred!(corrections, correction)
    index = findfirst(c -> c.type == correction.type, corrections)
    isnothing(index) && return push!(corrections, correction)
    preference(correction) >= preference(corrections[index]) &&
        (corrections[index] = correction)
    corrections
end
preference(correction) =
    (is_galileo_ggto(correction), correction.reference_week, correction.reference_time)
is_galileo_ggto(correction) =
    correction.type == "GAGP" &&
    !isnothing(correction.satellite_id) &&
    startswith(correction.satellite_id, 'E')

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

# Whether the leap seconds `new` are to be written over `current`: a count of
# GPS time over one of BDT, and then one announcing the next event over one
# that does not.
preferred_leap_seconds(current, ::Nothing) = false
preferred_leap_seconds(::Nothing, new::LeapSeconds) = true
preferred_leap_seconds(current::LeapSeconds, new::LeapSeconds) =
    leap_seconds_rank(new) > leap_seconds_rank(current)
leap_seconds_rank(leap_seconds::LeapSeconds) =
    (isempty(leap_seconds.time_system), !isnothing(leap_seconds.future_count))

end # module RINEXParserGNSSDecoderExt
