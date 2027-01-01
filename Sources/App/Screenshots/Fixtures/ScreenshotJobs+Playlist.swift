#if DEBUG
    import GrabberKit

    extension ScreenshotJobs {
        static var playlistChildren: [ScreenshotJob] {
            let states: [(String, JobState)] = [
                ("Choosing a microphone", .completed),
                ("Setting levels outdoors", .completed),
                ("Wind protection that works", .running),
                ("Monitoring while you record", .queued),
                ("Editing out handling noise", .failed(.unavailable)),
                ("Archiving your takes", .paused)
            ]
            return states.enumerated().map { offset, item in
                var job = ScreenshotJob(number: 101 + offset, title: item.0, state: item.1)
                job.group = playlistGroupID
                job.playlistIndex = offset + 1
                switch item.1 {
                case .running:
                    job.progress = ScreenshotJob.progress(0.61, of: 184_000_000, speed: 2_100_000, eta: 34)
                case .paused:
                    job.progress = ScreenshotJob.progress(0.12, of: 184_000_000)
                case .completed:
                    job.integrity = .passed
                    job.quality = "1080p"
                default:
                    break
                }
                return job
            }
        }
    }
#endif
