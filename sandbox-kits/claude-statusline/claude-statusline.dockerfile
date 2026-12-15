# syntax=docker/dockerfile:1

# Overlay recipe for the claude-statusline mixin. In v3 a mixin's image layers are
# its content (there is no files/ convention any more), so the scripts are baked in
# here and are already present when the install hook runs.
#
# The build stage creates the tree with explicit ownership: an overlay's directory
# entries override the base's, so a root-owned /home/agent from a bare COPY would
# take $HOME away from the agent user (uid/gid 1000 per the platform floor).
FROM alpine:3 AS build

COPY files/home/.claude/statusline/ /tmp/statusline/

RUN set -eux; \
    d=/out/home/agent/.claude/statusline; \
    mkdir -p "$d"; \
    install -m 0755 -o 1000 -g 1000 /tmp/statusline/statusline.sh "$d/statusline.sh"; \
    install -m 0755 -o 1000 -g 1000 /tmp/statusline/run.sh "$d/run.sh"; \
    chown 1000:1000 /out/home/agent /out/home/agent/.claude "$d"

FROM scratch
COPY --from=build /out /
