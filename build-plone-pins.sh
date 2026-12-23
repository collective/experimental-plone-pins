#!/bin/bash
set -xe
set -o pipefail

build_pins() (
    local plone_version=$1 python_version=$2
    local folder="plone${plone_version//./}-py${python_version//./}+"
    mkdir -p "$folder"
    cd "$folder"
    uv venv --allow-existing --seed --python "python${python_version}"
    source .venv/bin/activate
    pip install -U uv

    if [[ $plone_version == edge ]]; then
        # Plone edge version, use at your own risk
        uv pip install -U -r ../requirements.in
    else
        uv pip compile \
            --no-header \
            --no-annotate "https://dist.plone.org/release/${plone_version}-latest/constraints.txt" \
            ../requirements.in \
            --overrides ../plone62-overrides.txt \
            --constraints ../plone62-py311+/additional-constraints.txt \
            --output-file=requirements.txt
        uv pip install -U -r requirements.txt
    fi

    uv pip list --outdated > outdated-requirements.txt
    pip-audit > pip-audit-report.txt || true
    uv pip freeze > constraints.txt
    uvx --from plone.releaser manage constraints2versions -p constraints.txt
)

for python_version in 3.11 3.13; do
    build_pins 6.2 "$python_version"
    build_pins edge "$python_version"
done
