Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.SplashScreen");

SkilltronUI.view.SplashScreen = React.createClass({
    propTypes: {
        splashMessage: React.PropTypes.string,
        ctrCls: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            splashMessage: "Building the magic bridge from MyAcademy" // The message to display during the transition
        };
    },

    render: function () {
        var colorGray = "#c0c0c0";
        var colorDarkerGray = "#919191";
        var colorDarkestGray = "#5e5e5e";
        var colorLightBlue = "#c1d7e1";
        var colorBlue = "#84b0c4";
        return (
            <div className={"splash-screen-container " + this.props.ctrCls}>
                <div className="splash-message-container">
                    <div className="splash-message">{this.props.splashMessage}</div>
                    <div className="splash-screen-skater">
                        <AppIcon iconCls="icon-skater"/>
                    </div>
                </div>
                <div className="brick-container">
                    <div className="brick-row">
                        <SkilltronUI.view.SplashScreen.Brick
                            half={true}
                            fixed={true}
                            bcolor={colorGray}
                        />
                        <SkilltronUI.view.SplashScreen.Brick
                            fixed={true}
                            bcolor={colorDarkestGray}
                        />
                        <SkilltronUI.view.SplashScreen.Brick
                            bdelay="8s"
                            bcolor={colorLightBlue}
                        />
                        <SkilltronUI.view.SplashScreen.Brick
                            bdelay="7s"
                            bcolor={colorBlue}
                        />
                        <SkilltronUI.view.SplashScreen.Brick
                            bdelay="6s"
                            bcolor={colorLightBlue}
                        />
                        <SkilltronUI.view.SplashScreen.Brick
                            fixed={true}
                            bcolor={colorDarkestGray}
                        />
                        <SkilltronUI.view.SplashScreen.Brick
                            half={true}
                            fixed={true}
                            bcolor={colorGray}
                        />
                    </div>
                    <div className="brick-row">
                        <SkilltronUI.view.SplashScreen.Brick
                            fixed={true}
                            bcolor={colorDarkerGray}
                        />
                        <SkilltronUI.view.SplashScreen.Brick
                            bdelay="5s"
                            bcolor={colorLightBlue}
                        />
                        <SkilltronUI.view.SplashScreen.Brick
                            bdelay="4s"
                            bcolor={colorBlue}
                        />
                        <SkilltronUI.view.SplashScreen.Brick
                            bdelay="3s"
                            bcolor={colorLightBlue}
                        />
                        <SkilltronUI.view.SplashScreen.Brick
                            bdelay="2s"
                            bcolor={colorBlue}
                        />
                        <SkilltronUI.view.SplashScreen.Brick
                            fixed={true}
                            bcolor={colorDarkerGray}
                        />
                    </div>
                    <div className="brick-row">
                        <SkilltronUI.view.SplashScreen.Brick
                            half={true}
                            fixed={true}
                            bcolor={colorDarkerGray}
                        />
                        <SkilltronUI.view.SplashScreen.Brick
                            fixed={true}
                            bcolor={colorGray}
                        />
                        <SkilltronUI.view.SplashScreen.Brick
                            bdelay="1s"
                            bcolor={colorLightBlue}
                        />
                        <SkilltronUI.view.SplashScreen.Brick fixed={true}/>
                        <SkilltronUI.view.SplashScreen.Brick
                            bdelay="0s"
                            bcolor={colorBlue}
                        />
                        <SkilltronUI.view.SplashScreen.Brick
                            fixed={true}
                            bcolor={colorGray}
                        />
                        <SkilltronUI.view.SplashScreen.Brick
                            half={true}
                            fixed={true}
                            bcolor={colorDarkerGray}
                        />
                    </div>
                    <div className="brick-row">
                        <SkilltronUI.view.SplashScreen.Brick
                            fixed={true}
                            bcolor={colorDarkestGray}
                        />
                        <SkilltronUI.view.SplashScreen.Brick fixed={true}/>
                        <SkilltronUI.view.SplashScreen.Brick fixed={true}/>
                        <SkilltronUI.view.SplashScreen.Brick fixed={true}/>
                        <SkilltronUI.view.SplashScreen.Brick fixed={true}/>
                        <SkilltronUI.view.SplashScreen.Brick
                            fixed={true}
                            bcolor={colorDarkestGray}
                        />
                    </div>
                    <div className="brick-row">
                        <SkilltronUI.view.SplashScreen.Brick
                            fixed={true}
                            bcolor={colorGray}
                            bWidth="10%"
                        />
                        <SkilltronUI.view.SplashScreen.Brick fixed={true} bWidth="28%"/>
                        <SkilltronUI.view.SplashScreen.Brick fixed={true}/>
                        <SkilltronUI.view.SplashScreen.Brick fixed={true}/>
                        <SkilltronUI.view.SplashScreen.Brick fixed={true}/>
                        <SkilltronUI.view.SplashScreen.Brick
                            fixed={true}
                            bcolor={colorGray}
                            bWidth="10%"
                        />
                    </div>
                    <div className="brick-row">
                        <SkilltronUI.view.SplashScreen.Brick
                            half={true}
                            fixed={true}
                            bcolor={colorDarkestGray}
                        />
                        <SkilltronUI.view.SplashScreen.Brick fixed={true}/>
                        <SkilltronUI.view.SplashScreen.Brick fixed={true}/>
                        <SkilltronUI.view.SplashScreen.Brick fixed={true}/>
                        <SkilltronUI.view.SplashScreen.Brick fixed={true}/>
                        <SkilltronUI.view.SplashScreen.Brick fixed={true}/>
                        <SkilltronUI.view.SplashScreen.Brick
                            half={true}
                            fixed={true}
                            bcolor={colorDarkestGray}
                        />
                    </div>
                </div>
            </div>
        );
    }
});
