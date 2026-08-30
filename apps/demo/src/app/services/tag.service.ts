export async function getPopularTags(): Promise<string[]> {
  return fetch('/api/tags')
    .then(res => res.json())
    .then(res => res.tags);
}
