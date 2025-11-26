import React from "react";
import "../../../Styles/scss/SeasonalLoadingMask.scss";

class SeasonalLoadingMask extends React.Component {
    constructor(props) {
        super(props);
        this.state = {
            canShowGif: true,
        };
    }

    onError = () => {
        console.log("image failed to load");
        this.setState({
            canShowGif: false,
        });
    };

    render() {
        const imageUrl = LogoLoader.getClientSpecificSeasonalLoadingMask();
        return (
            <div className="season-loading-overlay">
                {this.state.canShowGif ? (
                    <img
                        src={imageUrl}
                        className="loading-gif"
                        onError={this.onError}
                    />
                ) : (
                    <SkilltronUI.util.LoadingMask shown={true} />
                )}
            </div>
        );
    }
}

SeasonalLoadingMask.propTypes = {};

SeasonalLoadingMask.defaultProps = {};

export default SeasonalLoadingMask;
