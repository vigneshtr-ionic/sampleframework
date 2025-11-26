Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.UnauthorizedResourceAccessView = React.createClass({

    propTypes: {
        accessType: React.PropTypes.string,
        user: React.PropTypes.object.isRequired
    },

    getDefaultProps: function () {
        return  {
            accessType: "",
        };
    },

    getInitialState: function() {
        return {unauthorizedImageLoaded: false};
      },

    onUnauthorizedImageLoad: function () {
        this.setState({
            unauthorizedImageLoaded: true
        });
    },

    render: function () {
        return (
            <div className={`forbidden-link-overall-container ${this.state.unauthorizedImageLoaded ? "" : "forbidden-link-hide"}`}>
                <div className='forbidden-link-container'>
                    <SkilltronUI.util.SlickImage 
                        imageUrl={'Images/unauthorized-401.svg'} 
                        onLoad={this.onUnauthorizedImageLoad} 
                        onError={this.onUnauthorizedImageLoad} 
                    />
                    <span className='forbidden-link-heading'>{Skilltron.app.AppHelper.getLocaleText('common.forbiddenLink.heading')}</span>
                    <span className='forbidden-link-subHeading'>{Skilltron.app.AppHelper.getLocaleText('common.forbiddenLink.subHeading').format(this.props.accessType)}</span>
                    <AppButton 
                        clickHandler={() => Skilltron.app.AppHelper.navigateToUrl(this.props.user.getStartPageForUser(null, true), false)}
                        buttonCls="discover-btn"
                        buttonLabel={S.getLocaleText("common.forbiddenLink.goToHome")}
                    />
                </div>
            </div>
        );
    }
});
