# Asset provenance and licensing

The six realistic scene plates used by `SpringLiveWidget`
(Brew, Line B, Calm, Fern, Tempo and Tide) were generated
specifically for the Spring UI project with an AI image
generator. They are not third-party stock photographs, video
frames, GIFs or copied artwork, and they contain no brand
logos, readable signage or identifiable people.

The plates are stored in the package as compressed WebP data
embedded in `lib/src/micro/live_widget_sprites.dart`, so
consumers need no asset-bundle configuration. Together they
add roughly 143 KB of image data (about 191 KB as base64
source).

They are distributed as part of this package under the same
MIT licence as the rest of Spring UI. As with any generated
media, the package maintainer should keep this provenance note
with the release and re-check the generator's current terms
before a commercial or pub.dev release.
