Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.video")

SkilltronUI.view.video.PlaybackIndicator = React.createClass({
    propTypes: {
        playbackData: React.PropTypes.array.isRequired,
        playbackDuration: React.PropTypes.number.isRequired
    },

    render: function () {
        if (this.props.playbackData.length === 0 /*||
            (this.props.playbackData.length === 1 && this.props.playbackData[0].start === 0)*/) {
            return null;
        }

        var sections = [], marginStart = 0;
        this.props.playbackData.forEach(function (sectionData, i) {
            const sectionEnd = (sectionData.end > this.props.playbackDuration) ? this.props.playbackDuration : sectionData.end;            
            var marginLeft = "{0}%".format(this.getAsPercentageOfPlaybackDuration(sectionData.start - marginStart)),
                sectionWidth = "{0}%".format(this.getAsPercentageOfPlaybackDuration(sectionEnd - sectionData.start));
            sections.push(
                <div className="played-section" style={{ marginLeft: marginLeft, width: sectionWidth }} key={i}>
                    <div className="section-info">
                        {"{0} to {1}".format(Date.formatToTimeString(sectionData.start), Date.formatToTimeString(sectionEnd))}
                    </div>
                </div>
            );
            marginStart = sectionEnd;
        }, this);

        return (
            <div className="playback-indicator">
                {sections}
            </div>
        );
    },

    getAsPercentageOfPlaybackDuration: function (value) {
        return this.props.playbackDuration > 0 ? (100 * value / this.props.playbackDuration) : 0;
    }
});
