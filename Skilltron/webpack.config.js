const path = require("path");

const MiniCssExtractPlugin = require("mini-css-extract-plugin").default;
const HtmlWebpackPlugin = require("html-webpack-plugin");
const CopyPlugin = require("copy-webpack-plugin");
const JsonMinimizerPlugin = require("json-minimizer-webpack-plugin");
const { ModuleFederationPlugin } = require("webpack").container;
const BundleAnalyzerPlugin = require('webpack-bundle-analyzer').BundleAnalyzerPlugin;
const ExternalTemplateRemotesPlugin = require("external-remotes-plugin");


const isDevelopment = process.env.NODE_ENV !== "production";

const getPlugins = (env) => {
    const plugins = [
        new HtmlWebpackPlugin({
            filename: "index.html",
            template: path.resolve("./public/index.html"),
            inject: true,
            hash: false,
            minify: true,
            scriptLoading: "defer",
            templateParameters: {
                version: env.VERSION || 1,
                isDevelopment: isDevelopment
            },
        }),
        new CopyPlugin({
            patterns: [
                {
                    from: "./public/Logo_Override.js",
                    to: "./Scripts/App/overrides/Logo_Override.js",
                    info: { minimized: true }, // Skips this file for minification process
                    transform(content, absoluteFrom) {
                        var regexForLO = /(version:)\s?".+",/ig;
                        var regexForServerLO = /(server:\s?".*",)/ig;
                        if (env.VERSION !== undefined) {
                            content = content.toString().replace(regexForLO, 'version: "' + env.VERSION + '",');
                        }
                        if (env.SERVER_URL !== undefined) {
                            content = content.toString().replace(regexForServerLO, 'server: "' + env.SERVER_URL + '",');
                        }
                        return content;
                    },
                },
                {
                    from: "./public/resfiles/*.json",
                    to: "./Scripts/App/data/resfiles/[name][ext]",
                    info: { minimized: false }, // Adds this file to minification process
                }
            ],
        }),
        new MiniCssExtractPlugin({
            filename: "./output/css/App.[name].[contenthash].css",
        }),
        new ModuleFederationPlugin({
            name: "skilltron",
            remotes: {
                /**
                 * - Remotes are configured dynamically in ModuleFederationHelper
                 * - Below window strings are configured in `bootstrap.js`
                 */
                "@disprz/components": `disprzComponents@[window.disprzComponentsEntryUrl]`,
                "react-library": `reactLibrary@[window.reactLibraryEntryUrl]`
            }
        }),
        new ExternalTemplateRemotesPlugin()
    ];
    if (env.ANALYZE) {
        plugins.push(new BundleAnalyzerPlugin());
    }
    return plugins;
};

module.exports = (env) => {
    return {
        mode: process.env.NODE_ENV,
        entry: path.join(__dirname, "./Scripts/bootstrap.js"),
        optimization: {
            minimize: !isDevelopment,
            minimizer: [
                `...`,
                new JsonMinimizerPlugin(),
            ],
            moduleIds: isDevelopment ? "named" : "deterministic",
            chunkIds: isDevelopment ? "named" : "deterministic",
            runtimeChunk: 'single',
            splitChunks: {
                chunks: 'all',
                cacheGroups: {
                    vendor: {
                        test: /[\\/]node_modules[\\/]/,
                        chunks: 'initial',
                    },
                },
            },
        },
        module: {
            rules: [
                {
                    test: /\.js$/,
                    exclude: /(node_modules|bower_components|hls.js)/,
                    use: {
                        loader: "babel-loader",
                        options: {
                            presets: ["@babel/preset-env"],
                        },
                    },
                },
                {
                    test: /\.s[ac]ss$/i,
                    use: [
                        {
                            loader: isDevelopment
                                ? "style-loader"
                                : MiniCssExtractPlugin.loader,
                        },
                        {
                            loader: "css-loader",
                            options: {
                                url: {
                                    filter: (url, resourcePath) => {
                                        if (
                                            url.includes("/Fonts/") ||
                                            url.includes("/Images/")
                                        ) {
                                            return false;
                                        }
                                        return true;
                                    },
                                },
                            },
                        },
                        {
                            loader: "sass-loader",
                        },
                    ],
                },
                {
                    test: /\.css$/i,
                    use: [
                        {
                            loader: MiniCssExtractPlugin.loader,
                        },
                        "css-loader",
                    ],
                },
                {
                    test: /\.(woff|woff2|eot|ttf|otf)$/i,
                    type: "asset/resource",
                    generator: {
                        emit: false
                    },
                },
                {
                    test: /\.svg/i,
                    exclude: /(node_modules)/,
                    generator: {
                        emit: false
                    },
                },
            ],
        },
        resolve: {
            fallback: {
                crypto: require.resolve("crypto-browserify"),
                events: require.resolve("events"),
                stream: require.resolve("stream-browserify"),
                vm: require.resolve("vm-browserify")
            },
        },
        plugins: getPlugins(env),
        output: {
            path: path.join(__dirname, ""),
            filename: "./output/js/bundle.[name].[contenthash].js",
            chunkFilename: "./output/js/chunk.[name].[contenthash].js",
            clean: false,
            publicPath: "auto",
            assetModuleFilename: '[file]'
            // publicPath: "http://localhost:3001/",
        },
        devServer: {
            static: {
                directory: path.join(__dirname, ""),
            },
            compress: true,
            host: "localhost.disprz.com",
            port: 3000,
            hot: true,
            open: true,
            client: {
                overlay: true,
            },
        },
        devtool: isDevelopment ? "eval-source-map" : "source-map", // Verify the performance of it
    };
};
