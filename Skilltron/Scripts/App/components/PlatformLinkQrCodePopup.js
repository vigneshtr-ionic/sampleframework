import React, { Component } from "react";
import PropTypes from "prop-types";
import Banner from "./Banner";

class PlatformLinkQrCodePopup extends Component {
    constructor(props) {
        super(props);

        this.state = {
            clientUrl: "",
        };
    }

    componentDidMount = () => {
        this.getClientUrl();
    };

    getClientUrl = () => {
        let clientName = LogoLoader.getLogoIdentifier();

        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getModularMonolithApiUrl(
                "v1/api/firebaseurl"
            ),
            headers: [
                {
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                },
            ],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: (response) => {
                this.setState({
                    clientUrl: JSON.parse(response),
                });
            },
        }).submitRequest({
            errorHandler: () => {
                this.setState({
                    clientUrl: `https://${clientName}`,
                });
            },
        });
    };

    printQRCode = () => {
        const qrCodeInfo = S.getLocaleText("topBar.platformQR.platformLinkTitle");
        const bannerText = S.getLocaleText("topBar.platformQR.bannerText");
        const qrCode = document.querySelector("#qr-code-content canvas");

        if (!qrCode) return;

        const dataUrl = qrCode.toDataURL();

        const windowContent = `
            <!DOCTYPE html>
            <html>
                <head>
                    <title>Print QR Code</title>
                    <style>
                        body {
                            font-family: Arial, sans-serif;
                            margin: 20px 10px;
                        }
                        .title {
                            margin-left: 50px;
                            font-weight: 600;
                        }
                        .image{
                            width: 420px;
                        }
                        .banner {
                            border: 1px solid #4285f6;
                            background-color: #F0F5FE;
                            padding: 8px;
                            border-radius: 8px;
                            display: flex;
                            align-items: start;
                            font-size: 14px;
                            line-height: 1.5;
                            color: #4a4a4a;
                            width: 305px;
                            margin-left: 51px;
                            margin-top: 20px;
                        }
                        .app-icon {
                            width: 21px;
                            height: 21px;
                            margin-right: 10px;
                        }
                    </style>
                </head>
                <body>
                    <div class="title">${qrCodeInfo}</div>
                    <img src="${dataUrl}" class="image">
                    <div class="banner">
                        <div class="app-icon">
                            <svg style="fill: #4285f6; width: 24px; height: 24px;">
                                <use xlink:href="Images/IconsSpriteV2.svg#wavy-info-icon"></use>
                            </svg>
                        </div>
                        <div>${bannerText}</div>
                    </div>
                </body>
            </html>
        `;

        const printWin = window.open("", "", `width=${screen.availWidth},height=${screen.availHeight}`);
        if (!printWin) return;

        printWin.document.open();
        printWin.document.write(windowContent);
        printWin.document.close();

        setTimeout(() => {
            printWin.focus();
            printWin.print();
        }, 500);
    };

    downloadQrCode = () => {
        const qrCode = document.querySelector("#qr-code-content canvas");
        if (!qrCode) return;

        const link = document.createElement("a");
        link.href = qrCode.toDataURL("image/jpeg");
        link.download = "platformLinkQrcode.jpeg";
        link.style.display = "none";

        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);
    };

    renderInfoBanner = () => {
        const bannerMsg = S.getLocaleText("topBar.platformQR.bannerText");
        return (
            <Banner
                bannerMsg={bannerMsg}
                ctrCls={"platform-qr-banner"}
                onClose={this.closeVersionBannerInfo}
            />
        );
    };

    render = () => {
        const { onClosePopup } = this.props;

        if (this.state.clientUrl.length === 0) {
            return <SkilltronUI.util.LoadingMask shown={true} />;
        } else {
            return (
                <div className="platformlink-qrcode-Popup-content corp-user-confirm-box">
                    <div className="cls-btn-container">
                        <AppButton
                            buttonCls="close-btn"
                            buttonIconCls="corp-close-icon"
                            isNewIcon={true}
                            clickHandler={() => onClosePopup(false)}
                        />
                    </div>

                    <div id="qr-code-content" className="qr-code-container">
                        <div className="qr-code-info">
                            {S.getLocaleText("topBar.platformQR.platformLinkTitle")}
                        </div>
                        <div className="qr-code-body">
                            {this.renderInfoBanner()}
                            <div className="qr-code">
                                <QRCode
                                    value={this.state.clientUrl}
                                    includeMargin={true}
                                    size={300}
                                />
                            </div>
                            <div
                                className="platform-url-link"
                                onClick={() => copyToClipboard(this.state.clientUrl)}
                            >
                                {S.getLocaleText("topBar.platformQR.copyPlatformURL")}
                                <SkilltronUI.util.CopyToClipBoard
                                    ctrCls="copy-link-logo"
                                    toolTipMessage={S.getLocaleText("topBar.platformQR.clickNCopyUrl")}
                                    clickToCopyText={this.state.clientUrl}
                                />
                            </div>

                            <div className="btns-container">
                                <AppButton
                                    buttonCls="outlined-button print-qr"
                                    buttonLabel={S.getLocaleText("topBar.platformQR.printQR")}
                                    clickHandler={this.printQRCode}
                                />
                                <AppButton
                                    buttonCls="outlined-button download-qr"
                                    buttonLabel={S.getLocaleText("topBar.platformQR.downloadQR")}
                                    clickHandler={this.downloadQrCode}
                                />
                            </div>
                        </div>
                    </div>
                </div>
            );
        }
    };
}

PlatformLinkQrCodePopup.propTypes = {
    onClosePopup: PropTypes.func,
};

PlatformLinkQrCodePopup.defaultProps = {
    onClosePopup: Utils.emptyFn,
};

export default PlatformLinkQrCodePopup;
