package com.kaizenkotoba

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews

class WordWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        // One new word shared by every placed instance of the widget.
        val word = WordRepository.next(context)
        ids.forEach { manager.updateAppWidget(it, buildViews(context, word)) }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_NEXT) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, WordWidgetProvider::class.java))
            onUpdate(context, manager, ids)
        }
    }

    private fun buildViews(context: Context, word: Word): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_word)
        views.setTextViewText(R.id.tv_word, word.word)
        views.setTextViewText(R.id.tv_reading, word.kana)
        views.setViewVisibility(R.id.tv_reading, if (word.showKana) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.tv_romaji, word.romaji)
        views.setTextViewText(R.id.tv_meaning, word.meaning)

        val intent = Intent(context, WordWidgetProvider::class.java).setAction(ACTION_NEXT)
        val pending = PendingIntent.getBroadcast(
            context, 0, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        views.setOnClickPendingIntent(R.id.widget_root, pending)
        return views
    }

    companion object {
        const val ACTION_NEXT = "com.kaizenkotoba.ACTION_NEXT_WORD"
    }
}
