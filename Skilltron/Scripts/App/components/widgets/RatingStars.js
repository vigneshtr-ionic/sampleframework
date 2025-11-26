Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.RatingStars = React.createClass({

    propTypes: {
        totalStarCount: React.PropTypes.number.isRequired,
        ratingStarCount: React.PropTypes.string.isRequired,
        appIconSize: React.PropTypes.number,
        showRateCountText: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return{
            appIconSize: 30,
            showRateCountText: false
        };
    },

    render: function () {
        var toRender,widthRatingValue = {
            width:"{0}px".format(this.props.appIconSize * this.props.ratingStarCount)
        };
        var leftRatingTextValue = {
            left:"{0}px".format(this.props.appIconSize * this.props.totalStarCount)
        };
        toRender = (
            <div className="rating-stars-ctr">
                <div className="total-rating-ctr">
                    {this.showTotalRatingStars(this.props.totalStarCount)}
                </div>
                <div className="rating-value-ctr" style={widthRatingValue}>
                    {this.calculateRatingValue(this.props.ratingStarCount)}
                </div>
                <div className="rate-text-ctr" style={leftRatingTextValue}>
                    {this.showRateCountText()}
                </div>
            </div>
        );
        return toRender;
    },

    showTotalRatingStars: function (totalRating) {
        var totalRatingStars = [];
        for (var count = 0; count < totalRating; count++) {
            totalRatingStars.push(
                <AppIcon iconCls="icon-starempty" key={count}/>
            );
        }
        return totalRatingStars;
    },

    calculateRatingValue: function (ratingValue) {
        var ratingValueStars = [];
        var roundedRatingValue = Math.ceil(ratingValue);
        for (var count = 0; count < roundedRatingValue; count++) {
            ratingValueStars.push(
                <AppIcon iconCls="icon-starfull" key={count}/>
            );
        }
        return ratingValueStars;
    },

    showRateCountText: function(){
        var rateCountText = "";
        if(this.props.showRateCountText){
            rateCountText = this.props.ratingStarCount;
        }
        return rateCountText;
    }
});