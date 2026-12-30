# The RINEX versions the writers write: the current one, and the last of the
# version 3 series for software that does not read version 4.

const DEFAULT_VERSION = 4.02
const LEGACY_VERSION = 3.05
const RINEX_VERSIONS = (DEFAULT_VERSION, LEGACY_VERSION)

"""
    check_version(version) -> Float64

Return the RINEX version `version`, or throw an `ArgumentError` if it is not one
the writers write: 4.02 or 3.05.
"""
function check_version(version::Real)
    version in RINEX_VERSIONS || throw(
        ArgumentError(
            "RINEX version $version is not written here; version is " *
            "$DEFAULT_VERSION, the default, or $LEGACY_VERSION",
        ),
    )
    Float64(version)
end

# What version 4 changed holds for every 4.xx written here.
is_version_4(version::Float64) = version >= 4
