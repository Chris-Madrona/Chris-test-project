/// Shortened examples of TMDB's answers, so tests never contact TMDB.
enum TMDBExamples {
    static let search = """
    {
      "page": 1,
      "results": [
        {
          "adult": false, "backdrop_path": null, "genre_ids": [28, 80], "id": 155,
          "original_language": "en", "original_title": "The Dark Knight",
          "overview": "Batman raises the stakes in his war on crime.", "popularity": 100.5,
          "poster_path": "/dark-knight.jpg", "release_date": "2008-07-16",
          "title": "The Dark Knight", "video": false, "vote_average": 8.5, "vote_count": 30000
        },
        {
          "adult": false, "genre_ids": [], "id": 2, "original_title": "Dark Blank",
          "overview": "", "poster_path": null, "release_date": "", "title": "Dark Blank"
        },
        { "id": 3, "title": "Dark Bare" }
      ],
      "total_pages": 1,
      "total_results": 3
    }
    """

    static let details = """
    {
      "adult": false, "budget": 63000000,
      "genres": [{ "id": 28, "name": "Action" }, { "id": 878, "name": "Science Fiction" }],
      "homepage": "", "id": 603, "imdb_id": "tt0133093", "original_title": "The Matrix",
      "overview": "A hacker learns the truth about his world.", "poster_path": "/matrix.jpg",
      "release_date": "1999-03-31", "runtime": 136, "status": "Released", "title": "The Matrix",
      "credits": {
        "cast": [{ "id": 6384, "name": "Keanu Reeves", "character": "Neo", "order": 0 }],
        "crew": [
          { "id": 9340, "name": "Lana Wachowski", "department": "Directing", "job": "Director" },
          { "id": 1091, "name": "Joel Silver", "department": "Production", "job": "Producer" },
          { "id": 9339, "name": "Lilly Wachowski", "department": "Directing", "job": "Director" }
        ]
      }
    }
    """

    static let detailsWithGaps = """
    {
      "genres": [], "id": 2, "overview": "", "poster_path": null, "release_date": "",
      "runtime": 0, "title": "Dark Blank", "credits": { "cast": [], "crew": [] }
    }
    """

    static let invalidKey = """
    { "status_code": 7, "status_message": "Invalid API key: You must be granted a valid key.", "success": false }
    """
}
