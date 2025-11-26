import { QRCodeSessionValidityType } from "./classroommodule/enum/Settings";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.ClassRoomModuleBatchQRCodeView = React.createClass({
    propTypes: {
        moduleName: React.PropTypes.string,
        batchName: React.PropTypes.string,
        sessionName: React.PropTypes.string,
        sessionStartDate: React.PropTypes.instanceOf(Date),
        sessionEndDate: React.PropTypes.instanceOf(Date),
        qrValiditySetting: React.PropTypes.object,
        qrCodeValue: React.PropTypes.string,
        onClose: React.PropTypes.func,
    },

    getDefaultProps() {
        return {
            qrCodeValue: "",
            onClose: Utils.emptyFn
        };
    },

    getInitialState() {
        return {
            isQRValid: false,
            qrValidityMsg: null,
        };
    },

    componentDidMount() {
        this.updateQRValidity();
    },

    componentWillUnmount() {
        clearInterval(this.qrValidityInterval);
    },

    getTitle() {
        const { moduleName, batchName, sessionName } = this.props;
        return(
            <div className="qr-code-info" ref={(el) => (this.titleRef = el)}>
                <b>{S.getLocaleText('orgReport.analytics.moduleNameLabel')} : {moduleName}</b>
                <b>{S.getLocaleText('skillDetailedView.creation.batchNamePlaceholder')} : {batchName}</b>
                <b>{S.getLocaleText('courseManagementView.batchDetails.sessionNameLabel')} : {sessionName}</b>
            </div>
        );
    },

    printQRCode() {
        const qrCodeCanvas = this.qrCodeRef?.querySelector("canvas");
        console.log('this.getTitle()', this.getTitle())

        if (!qrCodeCanvas && !this.titleRef) return;

        const dataUrl = qrCodeCanvas.toDataURL();
        const printWin = window.open('', '', `width=${screen.availWidth},height=${screen.availHeight}`);
        const title = this.titleRef.outerHTML;
        if (!printWin) return;

        printWin.document.write(`
            <!DOCTYPE html>
            <html>
            <head><title>Print QR Code</title></head>
            <style>
                .qr-code-info {
                    min-height: fit-content;
                    display: grid;
                    gap: 2px;
                    padding-block-end: 10px;
                }

                img {
                    padding: 10px;
                }
            </style>
            <body>
                ${title}
                <img src="${dataUrl}">
            </body>
            </html>
        `);

        printWin.document.close();
        printWin.addEventListener('load', () => {
            printWin.focus();
            printWin.print();
            printWin.close();
        }, true);
    },

    updateQRValidity() {
        const { sessionStartDate, sessionEndDate, qrValiditySetting } = this.props;
        if (!qrValiditySetting || !qrValiditySetting.enabled) {
            return;
        }

        const now = new Date();
        let from = new Date(sessionStartDate);
        let to = new Date(sessionEndDate);
        const { timingOption, minutesBefore, minutesAfter } = qrValiditySetting;

        switch (timingOption) {
            case QRCodeSessionValidityType.SESSION_START:
                from = new Date(sessionStartDate.getTime() - minutesBefore * 60000);
                to = new Date(sessionStartDate.getTime() + minutesAfter * 60000);
                break;

            case QRCodeSessionValidityType.SESSION_END:
                from = new Date(sessionEndDate.getTime() - minutesBefore * 60000);
                to = new Date(sessionEndDate.getTime() + minutesAfter * 60000);
                break;

            case QRCodeSessionValidityType.SESSION_BOTH:
                from = new Date(sessionStartDate.getTime() - minutesBefore * 60000);
                to = new Date(sessionEndDate.getTime() + minutesAfter * 60000);
                break;
        }

        const isQRValid = now >= from && now <= to;
        let qrValidityMsg = null;

        if (now < from) {
            qrValidityMsg = null;
        } else if (isQRValid) {
            const dateFmt = "MM/DD/YYYY, HH:mm";
            qrValidityMsg = (
                <div className="qr-validity-message">
                    <AppIcon iconCls={"success-v2"} isNewIcon={true} />
                    <p>
                        {S.getLocaleText("skillDetailedView.creation.qrCodeValidity")
                            .format(moment(from).format(dateFmt), moment(to).format(dateFmt))}
                    </p>
                </div>
            );
        } else {
            qrValidityMsg = (
                <div className="qr-validity-message error">
                    <AppIcon iconCls={"fail-v2"} isNewIcon={true} />
                    <p>{S.getLocaleText("skillDetailedView.creation.qrExpired")}</p>
                </div>
            );
        }

        this.setState({ isQRValid, qrValidityMsg });

        clearInterval(this.qrValidityInterval);
        if (isQRValid || Math.abs(now - from) < 30 * 60 * 1000) {
            this.qrValidityInterval = setInterval(this.updateQRValidity, 30 * 1000); // Every 30 secs
        }
    },

    render() {
        const { qrCodeValue, onClose } = this.props;
        const { qrValidityMsg } = this.state;

        return (
            <div id="qr-code-content" className="qr-code-container classroom-module">
                <div className="qr-code" ref={(el) => (this.qrCodeRef = el)}>
                    {this.getTitle()}
                    <QRCode value={qrCodeValue} size={450} />
                </div>
                {qrValidityMsg}
                <div className="btns-container">
                    <AppButton
                        buttonCls="print-qr-code-btn"
                        buttonLabel={S.getLocaleText("common.printButton")}
                        clickHandler={this.printQRCode}
                    />
                    <AppButton
                        buttonCls="qr-code-close-btn"
                        buttonLabel={S.getLocaleText("common.closeButton")}
                        clickHandler={onClose}
                    />
                </div>
            </div>
        );
    }
});
