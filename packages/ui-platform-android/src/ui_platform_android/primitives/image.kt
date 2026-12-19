// How the app's images load: Coil's, as AsyncImage draws them.
package dev.stack

import coil3.ImageLoader
import coil3.PlatformContext
import coil3.EventListener
import coil3.map.Mapper
import coil3.network.okhttp.OkHttpNetworkFetcherFactory
import okhttp3.OkHttpClient
import coil3.request.ErrorResult
import coil3.request.ImageRequest
import coil3.request.SuccessResult
import java.net.URI

/** How many images are loading, for the fact server, whose screenshots wait for them. */
object ImageLoading {
    @Volatile var count = 0
}

/** Coil's image loader for the app: a relative source is the app's site's (appSite), as a page's images are its
 *  site's on the web; its requests name the app, as a browser's name it (some sites refuse OkHttp's own name); and
 *  the images loading are counted. */
fun imageLoader(context: PlatformContext): ImageLoader = ImageLoader.Builder(context)
    .components {
        add(OkHttpNetworkFetcherFactory(callFactory = {
            val name = context.applicationInfo.loadLabel(context.packageManager)
            OkHttpClient.Builder().addInterceptor { chain ->
                chain.proceed(chain.request().newBuilder().header("User-Agent", "$name/1.0 (Android)").build())
            }.build()
        }))
        add(Mapper<String, String> { source, _ ->
            if (appSite == null || URI(source).isAbsolute) null else URI(appSite).resolve(source).toString()
        })
    }
    .eventListener(object : EventListener() {
        override fun onStart(request: ImageRequest) { ImageLoading.count++ }
        override fun onSuccess(request: ImageRequest, result: SuccessResult) { ImageLoading.count-- }
        override fun onError(request: ImageRequest, result: ErrorResult) { ImageLoading.count-- }
        override fun onCancel(request: ImageRequest) { ImageLoading.count-- }
    })
    .build()
