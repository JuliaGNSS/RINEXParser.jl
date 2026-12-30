# The navigation records of a whole system rather than of a satellite, which came
# with RINEX 4: system time offsets (STO), Earth orientation parameters (EOP) and
# ionosphere models (ION), RINEX 4.02 section 8.4.

"""
    SystemMessage

A record [`write_system_message!`](@ref) writes. Each type answers `record_type`,
`message_type`, `message_subtype`, `record_epoch`, `epoch_values` - what follows the
epoch on its line - `message_lines` and `transmission_epoch`.
"""
abstract type SystemMessage end

# The navigation messages each satellite system broadcasts system messages in
# (Table 21).
const SYSTEM_MESSAGE_TYPES = Dict(
    'G' => ("LNAV", "CNVX"),
    'R' => ("FDMA", "LXOC"),
    'E' => ("IFNV",),
    'C' => ("D1D2", "CNVX"),
    'J' => ("LNAV", "CNVX"),
    'I' => ("LNAV", "L1NV"),
    'S' => ("SBAS",),
)

# The source of a record: the satellite, or the constellation alone, and the message.
function check_message_source(satellite_system, prn, message_type)
    check_satellite_system(satellite_system)
    isnothing(prn) || check_satellite_number(satellite_system, prn)
    message_types = SYSTEM_MESSAGE_TYPES[satellite_system]
    message_type in message_types || throw(
        ArgumentError(
            "$(SATELLITE_SYSTEM_NAMES[satellite_system]) broadcasts no system message in " *
            "\"$message_type\"; RINEX 4.02 Table 21 gives it " *
            join(message_types, ", "),
        ),
    )
    nothing
end

# The labels of Table 26: a system's time less that of one before it.
const TIME_SYSTEM_LABELS = let codes = ("UT", "GP", "GL", "GA", "BD", "QZ", "IR", "SB")
    [codes[i] * codes[j] for i = 2:length(codes) for j = 1:(i-1)]
end
# The UTC realisation each offset from UTC refers to where there is one (Table 27).
const UTC_IDS = Dict(
    "GPUT" => "UTC(USNO)",
    "GLUT" => "UTC(SU)",
    "GAUT" => "UTCGAL",
    "BDUT" => "UTC(NTSC)",
    "QZUT" => "UTC(NICT)",
)

# Every UTC ID (section 5.4.9) and SBAS ID (Table A33).
const VALID_UTC_IDS = (
    "UTC(USNO)",
    "UTC(SU)",
    "UTCGAL",
    "UTC(NTSC)",
    "UTC(NICT)",
    "UTC(NPLI)",
    "UTCIRN",
    "UTC(OP)",
    "UTC(NIST)",
)
const VALID_SBAS_IDS =
    ("WAAS", "EGNOS", "MSAS", "GAGAN", "SDCM", "BDSBAS", "KASS", "A-SBAS", "SPAN")

# An empty ID is one not given.
check_offset_id(id, valid_ids, name) =
    isempty(id) ||
    id in valid_ids ||
    throw(ArgumentError("\"$id\" is not $name of RINEX 4.02: " * join(valid_ids, ", ")))

"""
    SystemTimeOffset(; satellite_system, prn = nothing, message_type, type,
        reference_epoch, transmission_time, a0, a1, a2 = 0.0, sbas_id = "", utc_id)

A system time offset (`STO`) record of a RINEX 4.02 navigation file (Table A33): the
offset `a0 + a1 Δt + a2 Δt²` in seconds, `Δt` from `reference_epoch`, less the whole
leap seconds. `type` names the two systems (Table 26): `"GPUT"` is GPS time less UTC,
`"GAGP"` Galileo time less GPS time.

`satellite_system`, and `prn` where the satellite matters, name the source, and
`message_type` the message (Table 21): `"LNAV"`, `"CNVX"` for the CNAV messages,
`"IFNV"` for Galileo's or `"D1D2"`. `reference_epoch` is in the time of the source
system, and `transmission_time` counts from the start of its week, so it may be negative
or longer than a week.

`utc_id` names the UTC realisation of an offset from UTC. It defaults to the one of
the system, `"UTC(USNO)"` for GPS, and has to be given for NavIC and SBAS, which have
several. `sbas_id` names the SBAS of an `"SBUT"` offset, e.g. `"EGNOS"`.
"""
struct SystemTimeOffset <: SystemMessage
    satellite_system::Char
    prn::Union{Nothing,Int}
    message_type::String
    type::String
    reference_epoch::DateTime
    transmission_time::Float64
    a0::Float64
    a1::Float64
    a2::Float64
    sbas_id::String
    utc_id::String
    function SystemTimeOffset(;
        satellite_system::Char,
        prn = nothing,
        message_type,
        type,
        reference_epoch,
        transmission_time,
        a0,
        a1,
        a2 = 0.0,
        sbas_id = "",
        utc_id = get(UTC_IDS, type, ""),
    )
        check_message_source(satellite_system, prn, message_type)
        type in TIME_SYSTEM_LABELS || throw(
            ArgumentError(
                "\"$type\" is not a system time offset; RINEX 4.02 Table 26 defines " *
                join(TIME_SYSTEM_LABELS, ", "),
            ),
        )
        endswith(type, "UT") == !isempty(utc_id) || throw(
            ArgumentError(
                "A utc_id names the UTC realisation of an offset from UTC, and of no " *
                "other; the $type offset has the utc_id \"$utc_id\"",
            ),
        )
        (type == "SBUT") == !isempty(sbas_id) || throw(
            ArgumentError(
                "An sbas_id names the SBAS of an SBUT offset, and of no other; the " *
                "$type offset has the sbas_id \"$sbas_id\"",
            ),
        )
        check_offset_id(sbas_id, VALID_SBAS_IDS, "an SBAS ID")
        check_offset_id(utc_id, VALID_UTC_IDS, "a UTC ID")
        new(
            satellite_system,
            prn,
            message_type,
            type,
            reference_epoch,
            transmission_time,
            a0,
            a1,
            a2,
            sbas_id,
            utc_id,
        )
    end
end

# The messages that broadcast Earth orientation parameters: those of Table A34, where LNAV
# is NavIC's, as GPS and QZSS broadcast them in their CNAV messages only (section 5.4.10).
const EARTH_ORIENTATION_SOURCES = (
    ('G', "CNVX"),
    ('J', "CNVX"),
    ('C', "CNVX"),
    ('I', "LNAV"),
    ('I', "L1NV"),
    ('R', "LXOC"),
)

"""
    EarthOrientation(; satellite_system, prn = nothing, message_type, reference_epoch,
        transmission_time, xp, yp, dut1)

An Earth orientation (`EOP`) record of a RINEX 4.02 navigation file (Table A34). `xp`
and `yp` are the pole coordinates in arc seconds and `dut1` is ΔUT1 in seconds, each as
broadcast: its value at `reference_epoch`, its rate per day and its rate per day
squared, zero where none is broadcast. ΔUT1 is UT1 less UTC, or UT1 less GPS time in
the GPS CNAV messages. The source and the times are given as for
[`SystemTimeOffset`](@ref).
"""
struct EarthOrientation <: SystemMessage
    satellite_system::Char
    prn::Union{Nothing,Int}
    message_type::String
    reference_epoch::DateTime
    transmission_time::Float64
    xp::NTuple{3,Float64}
    yp::NTuple{3,Float64}
    dut1::NTuple{3,Float64}
    function EarthOrientation(;
        satellite_system::Char,
        prn = nothing,
        message_type,
        reference_epoch,
        transmission_time,
        xp,
        yp,
        dut1,
    )
        check_message_source(satellite_system, prn, message_type)
        (satellite_system, message_type) in EARTH_ORIENTATION_SOURCES || throw(
            ArgumentError(
                "$(SATELLITE_SYSTEM_NAMES[satellite_system]) $message_type broadcasts " *
                "no Earth orientation parameters",
            ),
        )
        new(
            satellite_system,
            prn,
            message_type,
            reference_epoch,
            transmission_time,
            xp,
            yp,
            dut1,
        )
    end
end

"""
    KlobucharIonosphere(; satellite_system, prn = nothing, message_type, region = "",
        transmission_epoch, alpha, beta)

The Klobuchar ionosphere model (`ION` record) of a RINEX 4.02 navigation file (Table
A35), of GPS, BDS D1/D2, QZSS or NavIC LNAV: the four coefficients `alpha` and the four
`beta`, in seconds and semicircles as broadcast. `transmission_epoch` is the time it was
broadcast at, in the time of the system, and the source is given as for
[`SystemTimeOffset`](@ref). `region` tells the two sets of QZSS CNAV apart, `"WIDE"`
or `"JAPN"`, and is blank otherwise.
"""
struct KlobucharIonosphere <: SystemMessage
    satellite_system::Char
    prn::Union{Nothing,Int}
    message_type::String
    region::String
    transmission_epoch::DateTime
    alpha::NTuple{4,Float64}
    beta::NTuple{4,Float64}
    function KlobucharIonosphere(;
        satellite_system::Char,
        prn = nothing,
        message_type,
        region = "",
        transmission_epoch,
        alpha,
        beta,
    )
        check_message_source(satellite_system, prn, message_type)
        (satellite_system, message_type) in (
            ('G', "LNAV"),
            ('G', "CNVX"),
            ('C', "D1D2"),
            ('J', "LNAV"),
            ('J', "CNVX"),
            ('I', "LNAV"),
        ) || throw(
            ArgumentError(
                "$(SATELLITE_SYSTEM_NAMES[satellite_system]) $message_type broadcasts " *
                "no Klobuchar model of RINEX 4.02 Table A35",
            ),
        )
        regions =
            (satellite_system, message_type) == ('J', "CNVX") ? ("WIDE", "JAPN") : ("",)
        region in regions || throw(
            ArgumentError(
                "The region of the Klobuchar model is \"WIDE\" or \"JAPN\" for QZSS " *
                "CNVX and blank otherwise, not \"$region\" for " *
                "$(SATELLITE_SYSTEM_NAMES[satellite_system]) $message_type",
            ),
        )
        new(satellite_system, prn, message_type, region, transmission_epoch, alpha, beta)
    end
end

"""
    NeQuickGIonosphere(; prn = nothing, transmission_epoch, coefficients,
        disturbance_flags = nothing)

The NeQuick-G ionosphere model of Galileo (`ION` record) of a RINEX 4.02 navigation file
(Table A36): the `coefficients` `(ai0, ai1, ai2)` in solar flux units and degrees as
broadcast, at `transmission_epoch` in Galileo time. `disturbance_flags` packs the
ionospheric disturbance flags of regions 1 to 5, region 1 the highest bit; `nothing`,
where they are not known, is written blank.
"""
struct NeQuickGIonosphere <: SystemMessage
    prn::Union{Nothing,Int}
    transmission_epoch::DateTime
    coefficients::NTuple{3,Float64}
    disturbance_flags::Union{Nothing,Int}
    function NeQuickGIonosphere(;
        prn = nothing,
        transmission_epoch,
        coefficients,
        disturbance_flags = nothing,
    )
        isnothing(prn) || check_satellite_number('E', prn)
        isnothing(disturbance_flags) ||
            0 <= disturbance_flags < 32 ||
            throw(
                ArgumentError(
                    "The ionospheric disturbance flags are five bits, 0-31, not " *
                    "$disturbance_flags",
                ),
            )
        new(prn, transmission_epoch, coefficients, disturbance_flags)
    end
end

"""
    BDGIMIonosphere(; prn = nothing, transmission_epoch, coefficients)

The BDGIM ionosphere model of the BDS B-CNAV messages (`ION` record) of a RINEX 4.02
navigation file (Table A37): the nine `coefficients` in TECu as broadcast, at
`transmission_epoch` in BDT.
"""
struct BDGIMIonosphere <: SystemMessage
    prn::Union{Nothing,Int}
    transmission_epoch::DateTime
    coefficients::NTuple{9,Float64}
    function BDGIMIonosphere(; prn = nothing, transmission_epoch, coefficients)
        isnothing(prn) || check_satellite_number('C', prn)
        new(prn, transmission_epoch, coefficients)
    end
end

const DatedMessage = Union{SystemTimeOffset,EarthOrientation}
const IonosphereMessage = Union{KlobucharIonosphere,NeQuickGIonosphere,BDGIMIonosphere}

satellite_system(message::SystemMessage) = message.satellite_system
satellite_system(::NeQuickGIonosphere) = 'E'
satellite_system(::BDGIMIonosphere) = 'C'

record_type(::SystemTimeOffset) = "STO"
record_type(::EarthOrientation) = "EOP"
record_type(::IonosphereMessage) = "ION"

message_type(message::SystemMessage) = message.message_type
message_type(::NeQuickGIonosphere) = "IFNV"
message_type(::BDGIMIonosphere) = "CNVX"

message_subtype(::SystemMessage) = ""
message_subtype(message::KlobucharIonosphere) = message.region

record_epoch(message::DatedMessage) = message.reference_epoch
record_epoch(message::IonosphereMessage) = message.transmission_epoch

# An offset has its names behind the epoch, added by `write_system_message!`.
epoch_values(::SystemTimeOffset) = ()
epoch_values(message::EarthOrientation) = message.xp
epoch_values(message::KlobucharIonosphere) = message.alpha[1:3]
epoch_values(message::NeQuickGIonosphere) = message.coefficients
epoch_values(message::BDGIMIonosphere) = message.coefficients[1:3]

message_lines(message::SystemTimeOffset) =
    ((message.transmission_time, message.a0, message.a1, message.a2),)
message_lines(message::EarthOrientation) =
    ((nothing, message.yp...), (message.transmission_time, message.dut1...))
message_lines(message::KlobucharIonosphere) =
    ((message.alpha[4], message.beta[1:3]...), (message.beta[4],))
message_lines(message::NeQuickGIonosphere) = ((message.disturbance_flags,),)
message_lines(message::BDGIMIonosphere) =
    (message.coefficients[4:7], message.coefficients[8:9])

# When a message was broadcast. The weeks of every system start on a Sunday.
transmission_epoch(message::IonosphereMessage) = message.transmission_epoch
function transmission_epoch(message::DatedMessage)
    day = floor(message.reference_epoch, Day)
    week_start = day - Day(mod(dayofweek(day), 7))
    week_start + Millisecond(round(Int, message.transmission_time * 1000))
end

# What a record is of: the latest record of a slot is the one in force.
system_message_slot(message::SystemMessage) = (
    record_type(message),
    satellite_system(message),
    message_type(message),
    message_subtype(message),
    offset_names(message)...,
)

# Section 5.4.1: data that several satellites broadcast alike is written once, so
# neither the satellite nor the time of the broadcast tells two records apart.
system_message_key(message::SystemMessage) = (
    system_message_slot(message)...,
    (
        getfield(message, f) for f in fieldnames(typeof(message)) if
        !(f in (:prn, :transmission_time, :transmission_epoch))
    )...,
)

offset_names(::SystemMessage) = ()
offset_names(message::SystemTimeOffset) = (message.type, message.sbas_id, message.utc_id)

# `1X,A18` each, left-justified, ending with the last one given.
function add_offset_names!(record::RecordBuffer, message::SystemTimeOffset)
    names = offset_names(message)
    count = something(findlast(!isempty, names))
    for i = 1:count
        add_char!(record, ' ')
        add_text!(record, names[i])
        i == count || add_blanks!(record, 18 - length(names[i]))
    end
    record
end
add_offset_names!(record::RecordBuffer, ::SystemMessage) = record

"""
    write_system_message!(writer::RinexNavWriter, message; source = nothing) -> Bool

Append the record of a system message to a RINEX 4.02 navigation file, writing the file
header first if necessary: a [`SystemTimeOffset`](@ref), an [`EarthOrientation`](@ref), or
an ionosphere model, [`KlobucharIonosphere`](@ref), [`NeQuickGIonosphere`](@ref) or
[`BDGIMIonosphere`](@ref). [`system_messages`](@ref) gives those of a decoded message.

Returns whether the record was written: `false` for one whose contents were written
before, whichever satellite broadcast them and when, and for one the writer's
`overflow = :skip` left out. Throws an `ArgumentError` for a 3.05 file, whose header
carries this data, and if the header pins the file to another constellation.

`source` names the decoder the message comes from, as for [`write_ephemeris!`](@ref):
with it, contents this source changed back to are written once more.
"""
function write_system_message!(
    writer::RinexNavWriter,
    message::SystemMessage;
    source = nothing,
)
    is_version_4(writer.version) || throw(
        ArgumentError(
            "RINEX $(writer.version) has no $(record_type(message)) record; its header " *
            "carries the ionospheric and time system corrections",
        ),
    )
    system = satellite_system(message)
    pinned = writer.header.satellite_system
    isnothing(pinned) ||
        pinned == system ||
        throw(
            ArgumentError(
                "The $(record_type(message)) record is of satellite system '$system', not " *
                "of '$pinned' of the single-system header; leave the header's " *
                "satellite_system as nothing to write a mixed navigation file",
            ),
        )
    key = system_message_key(message)
    slot = system_message_slot(message)
    is_repetition!(writer, slot, key, source) && return false
    epoch = record_epoch(message)
    iszero(millisecond(epoch)) || throw(
        ArgumentError(
            "The epoch of the $(record_type(message)) record is $epoch, but it holds " *
            "whole seconds",
        ),
    )
    record = start_record!(writer.record)
    add_record_header!(
        record,
        record_type(message),
        system,
        message.prn,
        message_type(message),
        message_subtype(message),
    )
    add_blanks!(record, 4)
    add_record_epoch!(record, epoch)
    add_offset_names!(record, message)
    problem = add_orbit_values!(record, 0, epoch_values(message))
    end_line!(record)
    for (line_number, line) in enumerate(message_lines(message))
        isnothing(problem) || break
        problem = broadcast_orbit_line(record, line_number, line)
    end
    if !isnothing(problem)
        source = isnothing(message.prn) ? string(system) : satellite_id(system, message.prn)
        name = "the $(record_type(message)) record of $source"
        return reject_record(
            writer,
            key,
            record_field_problem(name, "the epoch line", "message line", problem),
        )
    end
    write_nav_record!(writer, slot, key, source)
    isnothing(writer.first_message_time) &&
        (writer.first_message_time = transmission_epoch(message))
    true
end
