/**
 * Created by ragu on 10-11-2016.
 */

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.buzz");

SkilltronUI.view.buzz.AudioPlayer = React.createClass({
    propTypes: {
        audioSource: React.PropTypes.string,
        showToolTip: React.PropTypes.bool,
        showVisualizer: React.PropTypes.bool
    },
    getDefaultProps: function () {
        return {
            showToolTip: true
        };
    },
    getInitialState: function () {
        return {
            player: null,
            playerState: 2, // 1 - playing 2 - paused
            clipDuration: 0,
            progressPercentage: 0,
            seekTipPosition: 0
        };
    },

    componentDidMount: function () {
        var me = this;
        var player = this.refs.audioPlayer;
        var progressBar = this.refs.progressbar;
        player.load();
        //this.showVisualizer();
        player.addEventListener('loadedmetadata', function () {
            me.setState({
                player: player,
                clipDuration: me.formatSecondsAsTime(player.duration)
            });
        });
        player.addEventListener('ended', function () {
            me.setState({
                playerState: 2,
                clipDuration: me.formatSecondsAsTime(player.duration)
            });
        });

        player.addEventListener('timeupdate', function () {
            me.setState({
                clipDuration: me.formatSecondsAsTime(player.currentTime),
                progressPercentage: Math.floor((100 / player.duration) * player.currentTime)
            });
        });

        progressBar.addEventListener('click', function (e) {
            e.stopPropagation();
            var clickedPosition = e.offsetX;
            var width = this.offsetWidth;
            player.currentTime = (clickedPosition / width) * player.duration;
        });

        progressBar.addEventListener('mouseover', function (e) {
            e.stopPropagation();
            var clickedPosition = e.offsetX;
            var width = this.offsetWidth;
            var seekToPosition = (clickedPosition / width) * player.duration;
            me.setState({
                seekTipTime: me.formatSecondsAsTime(seekToPosition),
                showSeekTip: true,
                seekTipPosition: clickedPosition
            });
        });

        /*progressBar.addEventListener('mousemove', function (e) {
         var clickedPosition = e.offsetX;
         var width = this.offsetWidth;
         var seekToPosition = (clickedPosition / width) * player.duration;
         me.setState({
         seekTipTime: me.formatSecondsAsTime(seekToPosition),
         showSeekTip: true,
         seekTipPosition: clickedPosition
         });
         });*/

        progressBar.addEventListener('mouseout', function (e) {
            if (me.state.showSeekTip) {
                setTimeout(function () {
                    me.setState({
                        showSeekTip: false
                    });
                }, 1200);
            }
        });
    },

    render: function () {
        var toRender;
        var playPauseIconCls = "icon-" + ((this.state.playerState === 1) ? "pause_s" : "play_s");
        var seekTipCls = (this.state.showSeekTip && this.props.showToolTip) ? 'showTip' : '';
        var percent = this.state.progressPercentage + "%";
        var visualizer = (this.props.showVisualizer) ? <canvas className="visualizer"/> : "";
        toRender = <div className="audio-player-cover">
            {visualizer}
            <audio ref="audioPlayer" src={this.props.audioSource}/>
            <div className="player-controls">
                <AppIcon iconCls="icon-audio"/>
                <AppButton buttonCls="play" buttonIconCls={playPauseIconCls} clickHandler={this.playPause}/>
                <span className={"seekTip " + seekTipCls}
                      style={{left: this.state.seekTipPosition + 43}}>{this.state.seekTipTime}</span>
                <div className="progress" ref="progressbar">
                    <div className="progress-bar progress-bar-info" style={{width: percent}}></div>
                </div>
                <span className="player-time">{this.state.clipDuration}</span>
            </div>
        </div>;
        return toRender;
    },

    playPause: function () {
        this.setState({
                playerState: (this.state.playerState === 1) ? 2 : 1
            },
            function () {
                if (this.state.playerState === 1) {
                    this.state.player.play();
                }
                else {
                    this.state.player.pause();
                }
            });
    },
    formatSecondsAsTime: function (secs) {
        if (isNaN(secs) || !isFinite(secs)) {
            return "";
        }
        var hr = Math.floor(secs / 3600);
        var min = Math.floor((secs - (hr * 3600)) / 60);
        var sec = Math.floor(secs - (hr * 3600) - (min * 60));

        if (min < 10) {
            min = "0" + min;
        }
        if (sec < 10) {
            sec = "0" + sec;
        }

        return min + ':' + sec;
    },

    showVisualizer: function () {
        if (this.props.showVisualizer) {
            //set up the different audio nodes we will use for the app
            var audioElement = this.refs.audioPlayer;
            var audioCtx = new (window.AudioContext || window.webkitAudioContext)();
            var analyser = audioCtx.createAnalyser();
            analyser.minDecibels = -90;
            analyser.maxDecibels = -10;
            analyser.smoothingTimeConstant = 0.85;

            var distortion = audioCtx.createWaveShaper();
            var gainNode = audioCtx.createGain();
            var biquadFilter = audioCtx.createBiquadFilter();
            var convolver = audioCtx.createConvolver();

            var canvas = document.querySelector('.visualizer');
            var canvasCtx = canvas.getContext("2d");
            WIDTH = canvas.width;
            HEIGHT = canvas.height;
            var source = audioCtx.createMediaElementSource(audioElement);
            source.connect(analyser);
            analyser.connect(distortion);
            distortion.connect(biquadFilter);
            biquadFilter.connect(convolver);
            convolver.connect(gainNode);
            gainNode.connect(audioCtx.destination);

            analyser.fftSize = 256;
            var bufferLength = analyser.frequencyBinCount;
            var dataArray = new Uint8Array(bufferLength);

            canvasCtx.clearRect(0, 0, WIDTH, HEIGHT);

            function draw() {
                var drawVisual = requestAnimationFrame(draw);

                analyser.getByteFrequencyData(dataArray);

                canvasCtx.fillStyle = 'rgb(0, 0, 0)';
                canvasCtx.fillRect(0, 0, WIDTH, HEIGHT);

                var barWidth = (WIDTH / bufferLength) * 2.5;
                var barHeight;
                var x = 0;

                for (var i = 0; i < bufferLength; i++) {
                    barHeight = dataArray[i];

                    canvasCtx.fillStyle = 'rgb(' + (barHeight + 100) + ',50,50)';
                    canvasCtx.fillRect(x, HEIGHT - barHeight / 2, barWidth, barHeight / 2);

                    x += barWidth + 1;
                }
            }

            draw();
        }
    }

});