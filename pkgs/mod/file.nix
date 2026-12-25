# An entry `mod fetch` printed, as its file: the store path rests on name and hash alone, so the copy `mod fetch` added satisfies either branch.
{ fetchurl, requireFile }:
{
  name,
  hash,
  url ? null,
  page ? null,
}:
if url != null then
  fetchurl { inherit name hash url; }
else
  requireFile {
    inherit name hash;
    message = ''
      ${name} is a mod file only the archive holds. Run `mod restore` if the archive has it,
      else `mod fetch ${if page != null then "'${page}'" else "FILE"}`.
    '';
  }
