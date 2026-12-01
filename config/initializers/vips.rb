require "vips"

# Turns off libvips' operation cache. It keeps up to 100MB of decoded images in the process in case
# the same operation runs again — but here each photo is processed once (its derivative, an export
# thumbnail), so the cache never pays off and only holds memory, in the same process that serves
# the web and runs the jobs on Render's 512MB instance. Measured locally on 40 50-megapixel photos
# through the app's path: 122MB still held at the end with the cache, 62MB without it (sc-378,
# after the instance ran out of memory during the evaluation with users).
Vips.cache_set_max(0)
