package com.kaizenkotoba

import android.content.Context
import kotlin.random.Random

data class Word(
    val word: String,
    val kana: String,
    val romaji: String,
    val meaning: String,
    val level: String
) {
    /** Kana-only words repeat themselves in the kana column; no point showing it twice. */
    val showKana: Boolean get() = kana != word
}

object WordRepository {
    private const val PREFS = "kaizen_kotoba"
    private const val KEY_LAST = "last_index"

    @Volatile
    private var cache: List<Word>? = null

    fun all(context: Context): List<Word> =
        cache ?: synchronized(this) {
            cache ?: load(context.applicationContext).also { cache = it }
        }

    private fun load(context: Context): List<Word> = runCatching {
        context.assets.open("words.txt").bufferedReader(Charsets.UTF_8).useLines { lines ->
            lines.map { it.trim() }
                .filter { it.isNotEmpty() && !it.startsWith("#") }
                .mapNotNull { line ->
                    val p = line.split("|")
                    if (p.size >= 5) Word(p[0], p[1], p[2], p[3], p[4]) else null
                }
                .toList()
        }
    }.getOrDefault(emptyList())

    /** Shown if words.txt is missing, empty or every line is malformed, instead of crashing the widget. */
    private val FALLBACK = Word("改善", "かいぜん", "kaizen", "words.txt has no valid lines", "-")

    /** Random word that is never the same as the previous one. */
    fun next(context: Context): Word {
        val words = all(context)
        if (words.isEmpty()) return FALLBACK
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val last = prefs.getInt(KEY_LAST, -1)
        var i = Random.nextInt(words.size)
        if (words.size > 1) while (i == last) i = Random.nextInt(words.size)
        prefs.edit().putInt(KEY_LAST, i).apply()
        return words[i]
    }
}
