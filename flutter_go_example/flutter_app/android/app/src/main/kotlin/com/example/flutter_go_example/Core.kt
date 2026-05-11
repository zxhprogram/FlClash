package com.example.flutter_go_example

class Core {
    companion object {
        init {
            System.loadLibrary("core")
        }
    }

    external fun init(path: String): Int
    external fun start(): Int
    external fun stop(): Int
    external fun invoke(method: String, args: String): String
}
