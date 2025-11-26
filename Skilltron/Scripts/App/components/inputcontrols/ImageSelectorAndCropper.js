import FileSelectionHelper from "../../helpers/FileSelectionHelper";
import FileSelectorView from "./FileSelectorView";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util")

// This component uses a Cropper library from https://github.com/fengyuanchen/cropperjs
SkilltronUI.util.ImageSelectorAndCropper = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        browseButtonCls: React.PropTypes.string,
        browseButtonLabel: React.PropTypes.string,
        browseButtonIconCls: React.PropTypes.string,
        label: React.PropTypes.string,
        defaultImageUrl: React.PropTypes.string,
        updatedImageUrl: React.PropTypes.string, // Need to change the name of updatedImageUrl
        allowedAspectRatio: React.PropTypes.number,
        autoCropArea: React.PropTypes.number,
        onReady: React.PropTypes.func,
        onSelectionCancelled: React.PropTypes.func,
        onImageError: React.PropTypes.func,
        disabled: React.PropTypes.bool,
        limitCropAreaToImage: React.PropTypes.bool,
        includeRecommendations: React.PropTypes.bool,
        textForRecommendations: React.PropTypes.string,
        defaultImages: React.PropTypes.array,
        maxFileSize: React.PropTypes.number, //max file size should be in MB
        fileSizeExceededMessage: React.PropTypes.string,
        toIncludeImageRotateOption: React.PropTypes.bool,
        imagePasteAllowed: React.PropTypes.bool,
        validateImageSize: React.PropTypes.bool,
        minImageWidth: React.PropTypes.number,
        minImageHeight: React.PropTypes.number,
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            label: "",
            browseButtonCls: "",
            limitCropAreaToImage: false,
            browseButtonLabel: "",
            defaultImageUrl: "",
            updatedImageUrl: "",
            allowedAspectRatio: Cropper.DEFAULTS.aspectRatio,
            autoCropArea: Cropper.DEFAULTS.autoCropArea,
            onReady: Utils.emptyFn,
            disabled: false,
            onSelectionCancelled: Utils.emptyFn,
            onImageError: Utils.emptyFn,
            includeRecommendations: false,
            textForRecommendations: "",
            defaultImages: [],
            maxFileSize: null,
            fileSizeExceededMessage: "",
            toIncludeImageRotateOption: false,
            imagePasteAllowed: true,
            validateImageSize: false,
            minImageWidth: 0,
            minImageHeight: 0,
        };
    },

    getInitialState: function () {
        return {
            viewState: (this.props.defaultImageUrl !== null && this.props.defaultImageUrl.length > 0) ? 2 : 1, // 1 - Image selection, 2 - Image Preview / Cropping
            imageDataUri: this.props.defaultImageUrl || "",
            localFileSelector: null,
            imageCropper: null,
            croppedSection: null,
            recommendedImages: this.props.defaultImages,
            providerInformation: null,
            isDefaultLoaded: true,
            page: 1,
            loading: 2, // 1 - Pexel Service is triggered, 2 - Pexel Images are loaded
            imageRecommendationsTotalCount: 0,
            failedImageFiletype: '',
        };
    },

    componentDidMount: function () {
        const isToBindEvent = !this.props.disabled && this.props.imagePasteAllowed;
        FileSelectionHelper.addFilePasteEvent(isToBindEvent, this.captureClipboardImage);

        if (this.props.includeRecommendations) {
            var totalWidth = this.refs.imageSelector.getBoundingClientRect().width / 2;
            var itemsPerRow = Math.floor((totalWidth - 50) / 120); // 50 - is margin width of 5 item assuing atmost 5 images will come. 120 - width of a single image
            this.setState({
                totalWidth: totalWidth,
                itemsPerPage: itemsPerRow * 2,
            });
        }
    },

    componentWillReceiveProps: function (nextProps) {
        if (nextProps.updatedImageUrl && nextProps.updatedImageUrl !== this.props.updatedImageUrl) {
            this.setState({
                viewState: 2,
                imageDataUri: nextProps.updatedImageUrl
            }, function () {
                if (this.state.imageCropper) {
                    this.state.imageCropper.replace(this.state.imageDataUri)
                }
            })
        }

        if (this.props.includeRecommendations && nextProps.textForRecommendations !== this.props.textForRecommendations) {
            this.setState({
                page: 1
            }, function () {
                this.getRecommendedImages(nextProps.textForRecommendations);
            })
        }
    },

    componentWillUnmount: function () {
        if (this.state.imageCropper) {
            this.state.imageCropper.destroy();
        }
        const isToUnBindEvent = !this.props.disabled && this.props.imagePasteAllowed;
        FileSelectionHelper.removeFilePasteEvent(isToUnBindEvent, this.captureClipboardImage);
    },

    render: function () {
        var toRender;
        var clickHandler = Utils.emptyFn;
        var hoverCLs = "";
        var imageRotateOptions = "";
        if (this.state.viewState === 1) {
            clickHandler = !this.props.disabled ? this.selectFileFromLocalDisk : Utils.emptyFn;
            hoverCLs = !this.props.disabled ? "pointer-cls" : "disabled-pointer";
            toRender = <FileSelectorView
                            customLabel={this.props.label} />
        } else {
            var imageUrl = this.state.imageDataUri.length > 0 ? this.state.imageDataUri :
                URL.createObjectURL(this.state.localFileSelector.getFile());
            toRender = <img id="previewImage"
                            className="preview-image"
                            onLoad={this.initializeImageCropper}
                            ref="previewImageElement"
                            src={imageUrl}
                            onError={this.onImageError}/>;
        }
        if (this.props.includeRecommendations) {
            var isShutterStockProvider = this.isShutterStockProvider(this.state.providerInformation?.name);
            var imagesToRender = this.state.loading === 1 ? this.getLoadingView(isShutterStockProvider) : this.getImagesToRender(isShutterStockProvider);
        }
        if (this.props.toIncludeImageRotateOption && this.state.viewState !== 1) {
            imageRotateOptions = (<div className={"image-rotate-buttons"}>
                <AppButton buttonCls={"rotate clock-wise"}
                           buttonIconCls="corp-refresh-icon"
                           isNewIcon={true}
                           clickHandler={this.rotate.bind(null, 90)}/>
                <AppButton buttonCls={"rotate anti-clock-wise"}
                           buttonIconCls="corp-refresh-icon"
                           isNewIcon={true}
                           clickHandler={this.rotate.bind(null, -90)}/>
            </div>);
        }

        return (
            <div className={"image-selector-ctr {0}".format(this.props.ctrCls)} ref="imageSelector">
                {imagesToRender}
                <div
                    className={"image-selector-cropper dotted-border {0} {1}".format(this.props.includeRecommendations ? "resize" : "", hoverCLs)}
                    onClick={clickHandler}>
                    {toRender}
                    <div className={"image-action-buttons {0}".format(this.state.viewState === 1 ? "hide" : "")}>
                        <AppButton buttonIconCls="corp-close-icon"
                                   disabled={this.props.disabled}
                                   isNewIcon={true}
                                   clickHandler={this.selectAnotherImage}
                                   buttonCls="close-preview"/>
                    </div>
                    {imageRotateOptions}
                    <div className={"image-zoom-buttons {0}".format(this.state.viewState === 1 ? "hide" : "")}>
                        <AppButton buttonCls="zoom-in"
                                   isNewIcon={true}
                                   buttonIconCls="corp-plus-icon"
                                   clickHandler={this.zoomIn}/>
                        <AppButton buttonCls="zoom-out"
                                   isNewIcon={true}
                                   buttonIconCls="corp-minus-icon"
                                   clickHandler={this.zoomOut}/>
                    </div>
                </div>
                <div className={"footer-ctr"}>
                    {this.props.includeRecommendations ? this.renderPoweredByContainer() : ""}
                    {!this.state.isDefaultLoaded ? this.renderPaginationCtr() : ""}
                </div>
                {this.renderFailedImageAlert()}
            </div>
        );
    },

    renderFailedImageAlert: function () {
        const { failedImageFiletype } = this.state;
        if (failedImageFiletype !== '') {
            return <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                <SkilltronUI.util.CorporateUserConfirmationAlert
                    messageText={S.getLocaleText("common.isNotSupported").format(failedImageFiletype)}
                    displayNoButton={false}
                    yesButtonText={S.getLocaleText("common.okayButton")}
                    onSubmit={this.closeFailedImageAlert}/>
            </SkilltronUI.util.LocalizedOverlay>
        }
    },

    closeFailedImageAlert: function () {
        this.setState({
            failedImageFiletype: ''
        })
    },

    onFileSelectionImageFailed: function (filetype) {
        this.setState({
            failedImageFiletype: filetype
        })
    },

    initializeImageCropper: function () {
        if (!this.state.imageCropper) {
            var me = this;
            var imageElement = ReactDOM.findDOMNode(me.refs.previewImageElement);
            var cropper = new Cropper(imageElement, {
                aspectRatio: me.props.allowedAspectRatio,
                autoCropArea: me.props.autoCropArea,
                viewMode: me.props.limitCropAreaToImage ? 1 : 0,
                zoomable: true,
                zoomOnWheel: false,
                minCropBoxWidth: Math.ceil(50 * me.props.allowedAspectRatio),
                minCropBoxHeight: 50,
                built: function (e) {
                    if (me.props.validateImageSize && me.props.minImageWidth !== 0 && me.props.minImageHeight !== 0) {
                        if (imageElement.width < me.props.minImageWidth || imageElement.height < me.props.minImageHeight) {
                            Skilltron.app.AppHelper.showToast({
                                toastText: S.getLocaleText("admin.certificatesBuilder.insufficientImageSize").format(`${me.props.minImageWidth}x${me.props.minImageHeight}`)
                            });
                            me.state.imageCropper.destroy();
                            me.setState({
                                imageCropper: null,
                                viewState: 1
                            });
                        }
                        else {
                            setTimeout(function () {
                                me.approveCroppedImage();
                            }, 1000);
                        }
                    }
                    else {
                        if (imageElement.src.length > 0 && imageElement.src.startsWith("http")) {
                            FileSelectionHelper.urlToBase64(imageElement.src, function (base64, fileType) {
                                if (me.state.imageCropper) {
                                    me.state.imageCropper.replace(base64);
                                } else {
                                    me.props.onReady(base64);
                                }
                            });
                        } else {
                            setTimeout(function () { //To ensure large sized images are loaded.*/
                                me.approveCroppedImage();
                            }, 1000);
                        }
                    }
                },
                cropend: function (e) {
                    me.approveCroppedImage();
                }
            });
            me.setState({
                imageCropper: cropper
            });
        }
    },

    approveCroppedImage: function () {
        var croppedImageDataUrl = this.state.imageCropper.getCroppedCanvas()?.toDataURL();
        this.props.onReady(croppedImageDataUrl, this.state.imageData?.imageId);
    },

    selectFileFromLocalDisk: function () {
        const fileSelector = this.state.localFileSelector;
        const allowedFileTypes = ["jpg", "png", "bmp", "jpeg"];
        FileSelectionHelper.openLocalFileSelector(fileSelector, allowedFileTypes, this.onLocalFileSelected, this.onFileSelectionImageFailed, this.setFileSelector)
    },

    setFileSelector (fileSelector) {
        this.setState({
            localFileSelector: fileSelector
        }, () => fileSelector.openFileBrowser())
    },

    onLocalFileSelected: function () {
        const { fileSizeExceededMessage, maxFileSize } = this.props;
        const { localFileSelector } = this.state;
        FileSelectionHelper.fileSizeExceedMessage(localFileSelector, maxFileSize, fileSizeExceededMessage, () => {
            this.setState({
                viewState: 2,
                imageDataUri: ""
            });
        })
    },

    selectAnotherImage: function (isOnError) {
        if (this.state.imageCropper) {
            this.state.imageCropper.destroy();
        }
        var me = this;
        this.setState({
            viewState: 1,
            imageCropper: null,
            imageDataUri: ""
        }, function () {
            if (isOnError) {
                me.props.onImageError();
            } else {
                me.props.onSelectionCancelled();
            }
        });
    },

    rotate: function (degree) {
        if (this.state.imageCropper) {
            this.state.imageCropper.rotate(degree);
            this.approveCroppedImage();
        }
    },

    zoomIn: function () {
        if (this.state.imageCropper) {
            this.state.imageCropper.zoom(0.1);
            this.approveCroppedImage();
        }
    },

    zoomOut: function () {
        if (this.state.imageCropper) {
            this.state.imageCropper.zoom(-0.1);
            this.approveCroppedImage();
        }
    },

    onImageError: function () {
        this.selectAnotherImage(true);
    },

    captureClipboardImage: function (e) {
        var currentFocusedElement = document.activeElement;
        if (["INPUT", "TEXTAREA"].contains(currentFocusedElement.tagName)) {
            console.log("Ignoring clipboardevent on ImageSelector, as another element is currently active.");
            return;
        }

        var items = (e.clipboardData || e.originalEvent.clipboardData).items, me = this;

        for (var index in items) {
            var item = items[index];
            if (item.kind === "file") {
                var blob = item.getAsFile();
                if (blob.type && blob.type.indexOf("image/") === 0) { // Proceed to read only images on the clipboard
                    var reader = new FileReader();
                    reader.onload = function (event) {
                        var imageDataUri = event.target.result;
                        if (me.state.viewState === 1) {
                            me.setState({
                                viewState: 2,
                                imageDataUri: imageDataUri
                            });
                        } else if (me.state.imageCropper) {
                            me.setState({
                                imageDataUri: imageDataUri
                            }, function () {
                                me.state.imageCropper.replace(imageDataUri);
                            });
                        }
                    };
                    reader.readAsDataURL(blob);
                    break;
                } else {
                    console.log("Ignoring Clipboard data; Found MIME-TYPE: " + blob.type);
                }
            }
        }
    },

    getRecommendedImages: function (searchText) {
        if (searchText) {
            this.setState({
                loading: 1
            });
            var me = this;
            var getRecommendedImages = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getImageSearchMicroServiceAPIUrl("images"),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify({
                    "title": searchText,
                    "description": "",
                    "orientation": "Horizontal"
                }),
                excludeCredentials: true,
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callback: function (response) {
                    var data = JSON.parse(response);
                    if (data.images.length > 0) {
                        const itemWidth = 100;
                        const horizontalMargin = 24;
                        const sumOfItemWidthAndMargin = itemWidth + horizontalMargin;
                        const itemsPerRow = Math.floor((me.refs.imageSelector.getBoundingClientRect().width / 2) / sumOfItemWidthAndMargin);
                        const itemsPerPage = me.isShutterStockProvider(data.providerName) ? itemsPerRow * 3 : me.state.itemsPerPage;
                        for (var i = 0; i < me.props.defaultImages.length; i++) {
                            data.images.push(me.props.defaultImages[i]);
                        }
                        me.setState({
                            imageRecommendationsTotalCount: data.images.length,
                            recommendedImages: data.images,
                            isDefaultLoaded: false,
                            loading: 2,
                            providerInformation: {
                                name: data.providerName,
                                url: data.providerUrl
                            },
                            itemsPerPage
                        });
                    } else if (!me.state.isDefaultLoaded || !searchText) {
                        me.setDefaultImages();
                    } else {
                        me.setState({
                            loading: 2
                        });
                    }
                }
            });
            getRecommendedImages.submitRequest({
                scope: this, errorHandler: function (status, statusText, responseText) {
                    me.setDefaultImages();
                }
            });
        } else {
            this.setDefaultImages();
        }
    },

    isShutterStockProvider: function (providerName) {
        return providerName?.toLowerCase() === 'shutterstock'
    },

    setDefaultImages: function () {
        this.setState({
            imageRecommendationsTotalCount: this.props.defaultImages.length,
            recommendedImages: this.props.defaultImages,
            isDefaultLoaded: true,
            loading: 2,
            page: 1
        });
    },

    setImage: function (img) {
        this.props.onSelectionCancelled();
        if (this.isShutterStockProvider(this.state.providerInformation?.name)) {
            this.cropShutterStockImage(img);
        } else {
            this.setImageData(img, img.largeImageUrl)
        }
    },

    setImageData(imageData, imageUrl) {
        this.setState({
            viewState: 2,
            imageData: imageData,
            imageDataUri: imageUrl,
        }, function () {
            if (this.state.imageCropper) {
                this.state.imageCropper.replace(this.state.imageDataUri)
            }
        });
    },

    cropShutterStockImage(imageData) {
        const image = new Image();
        if (!!imageData?.largeImageWidth && !!imageData?.largeImageHeight) {
            const cropWidth = imageData.largeImageWidth;
            const cropHeight = imageData.largeImageHeight - 20;
            const canvas = document.createElement('canvas');
            const context = canvas.getContext('2d');
            canvas.width = cropWidth;
            canvas.height = cropHeight;
            image.crossOrigin = "anonymous";
            image.src = imageData.largeImageUrl;
            image.onload = (() => {
                context.drawImage( image, 0, 0, cropWidth, cropHeight, 0, 0, cropWidth, cropHeight);
                this.setImageData(imageData, canvas.toDataURL());
            });
        } else {
            this.setImageData(imageData, imageData.largeImageUrl)
        }
    },

    setPage: function (page) {
        this.setState({
            page: page
        });
    },

    getImagesToRender: function (isShutterStockProvider) {
        var imagesToRender = "";
        if (this.props.includeRecommendations) {
            var imageContainerList = [];
            var start = (this.state.page - 1) * this.state.itemsPerPage;
            var end = ((this.state.page * this.state.itemsPerPage)) < this.state.recommendedImages.length ? (this.state.page * this.state.itemsPerPage) : this.state.recommendedImages.length;
            for (var i = start; i < end; i++) {
                var style = {};
                if (isShutterStockProvider) {
                    style = {
                        height: this.state.recommendedImages[i]?.smallImageHeight || 67,
                        width: this.state.recommendedImages[i]?.smallImageWidth || 100
                    }
                }
                let slickImageComponent = <SkilltronUI.util.SlickImage key={i}
                                                                       onClick={this.setImage.bind(null, this.state.recommendedImages[i])}
                                                                       imageUrl={this.state.recommendedImages[i].smallImageUrl}
                                                                       ctrCls={`${isShutterStockProvider ? 'recommendation-image-shutterstock' : 'recommendation-image'}`}
                                                                       style={style}/>


                let imageSelectorWrapper = this.state.recommendedImages[i]?.photoTakenBy ? (
                    <div className="recommendation-image-ctr">
                      <div className="recommendation-image-provider">
                        <a
                          href={this.state.recommendedImages[i]?.creditUrl}
                          target="_blank"
                          rel="noreferrer"
                        >
                          {this.state.recommendedImages[i].photoTakenBy}
                        </a>
                      </div>
                      {slickImageComponent}
                    </div>
                  ) : (
                    <div className="recommendation-image-ctr">
                        {slickImageComponent}
                    </div>
                  )

                let imageContainer = isShutterStockProvider ?
                    <div className={'recommendation-image-container'}>
                        {slickImageComponent}
                    </div> : imageSelectorWrapper;
                imageContainerList.push(
                    imageContainer
                )
            }

            if (this.state.recommendedImages.length > 0) {
                imagesToRender = (
                    <div className={"default-images"}>
                        <div className={"img-ctr"}>
                            {imageContainerList}
                        </div>
                    </div>
                )
            }
        }
        return imagesToRender;
    },

    renderPaginationCtr: function () {
        var paginationList = [];
        var paginationCarousalCount = Math.ceil(this.state.imageRecommendationsTotalCount / this.state.itemsPerPage)
        for (var i = 1; i <= paginationCarousalCount; i++) {
            paginationList.push(<li onClick={this.setPage.bind(null, i)}
                                    className={"{0}".format(this.state.page === i ? "active" : "")}/>);
        }

        return <div className={"pagination-ctr"}>
            <ol className="carousel-indicators">
                {paginationList}
            </ol>
        </div>
    },

    getLoadingView: function (isShutterStockProvider) {
        var loadingCtr = [];
        for (var i = 0; i < this.state.itemsPerPage; i++) {
            loadingCtr.push(<div
                className={`show-loading-placeholder loader ${isShutterStockProvider ? 'loader-shutterstock' : ''}`}/>)
        }
        return <div className={"default-images loading-view"}>
            <div className={"img-ctr"}>{loadingCtr}</div>
        </div>;
    },

    renderPoweredByContainer: function () {
        if (this.state.isDefaultLoaded) {
            return;
        }
        return <div className={"powered-by-ctr"}>
            <div className={"powered-by-text"}>
            {S.getLocaleText("inputControls.imageSelectorAndCropper.poweredByLabel")}&nbsp;
            <a href={this.state.providerInformation.url} target="_blank">
              {`${this.state.providerInformation.name}`}
            </a>
            , {S.getLocaleText("inputControls.imageSelectorAndCropper.agreeLabel")}
            <a href={`${this.state.providerInformation.url}/license`} target="_blank" rel="noreferrer">
              &nbsp;{S.getLocaleText("inputControls.imageSelectorAndCropper.licenseLabel")}
            </a>
            &nbsp;{S.getLocaleText("inputControls.imageSelectorAndCropper.conjunctionLabel")}
            <a href={`${this.state.providerInformation.url}/terms`} target="_blank" rel="noreferrer">
              &nbsp;{S.getLocaleText("inputControls.imageSelectorAndCropper.termsOfServiceLabel")}
            </a>.
            </div>
        </div>
    }
});
